<?php

namespace App\Services;

use App\Models\PengaturanToko;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;

/**
 * Satu-satunya tempat menghitung opsi ongkir (RajaOngkir, dengan cadangan berbasis jarak).
 * Dipakai oleh /api/ongkir dan oleh checkout, sehingga tarif yang ditawarkan ke pelanggan
 * dan tarif yang divalidasi saat pesanan dibuat berasal dari perhitungan yang sama.
 */
class PenghitungOngkir
{
    /** Hasil asli RajaOngkir disimpan sebentar agar penawaran & checkout konsisten. */
    private const MENIT_CACHE = 10;

    /** Berat per item (gram) — sama dengan asumsi di aplikasi mobile. */
    public const GRAM_PER_ITEM = 500;

    public function __construct(protected RajaOngkirService $rajaOngkir)
    {
    }

    public static function beratDariJumlah(int $totalItem): int
    {
        return max(1, $totalItem) * self::GRAM_PER_ITEM;
    }

    /**
     * Daftar opsi ongkir ke tujuan.
     *
     * @return array<int, array<string, mixed>>
     */
    public function opsi(
        string $destinationId,
        int $weight,
        ?string $originInput = null,
        ?string $courierInput = null,
        ?float $latTujuan = null,
        ?float $lngTujuan = null,
        string $namaTujuan = '',
    ): array {
        $pengaturan = PengaturanToko::getPengaturan();
        $originId = $originInput ?: (string) ($pengaturan->kota_id ?: PengaturanToko::KOTA_ID_DEFAULT);
        // Mapping ID lama Sleman (501) ke ID Komerce V1 (31517) jika belum diperbarui di DB
        if ($originId === '501') {
            $originId = '31517';
        }
        $courier = $courierInput ?: (string) ($pengaturan->kurir_aktif ?: 'jne:sicepat:jnt:pos');

        $kunciCache = 'ongkir:' . md5(implode('|', [$originId, $destinationId, $weight, $courier]));
        if (is_array($tersimpan = Cache::get($kunciCache)) && $tersimpan) {
            return $tersimpan;
        }

        $hasil = $this->rajaOngkir->cekOngkir(
            originId: $originId,
            destinationId: $destinationId,
            weight: $weight,
            courier: $courier,
        );

        $daftarOngkir = $this->formatHasil($hasil);

        if ($daftarOngkir) {
            Cache::put($kunciCache, $daftarOngkir, now()->addMinutes(self::MENIT_CACHE));

            return $daftarOngkir;
        }

        // Fallback otomatis berbasis jarak (Haversine) bila RajaOngkir API gagal/kosong
        Log::warning('Ongkir memakai fallback jarak karena RajaOngkir tidak memberi hasil', [
            'origin' => $originId,
            'destination' => $destinationId,
            'destination_name' => $namaTujuan,
            'respons' => $hasil['message'] ?? ($hasil['meta']['message'] ?? null),
        ]);

        $jarakKm = $this->estimasiJarakTujuan(
            latTujuan: $latTujuan,
            lngTujuan: $lngTujuan,
            namaTujuan: $namaTujuan,
            destinationId: $destinationId,
            originId: $originId,
            pengaturan: $pengaturan,
        );

        return $this->rajaOngkir->hitungOngkirBerdasarkanJarak(
            jarakKm: $jarakKm,
            weightGram: $weight,
            courier: $courier,
        );
    }

    /** Apakah [tarif] benar-benar salah satu tarif yang dihitung server untuk tujuan ini. */
    public function tarifValid(int $tarif, array $opsi): bool
    {
        foreach ($opsi as $o) {
            if ((int) ($o['tarif'] ?? -1) === $tarif) {
                return true;
            }
        }

        return false;
    }

    /** Format hasil RajaOngkir (Komerce V1 flat `data` dan legacy `rajaongkir.results`). */
    private function formatHasil(array $hasil): array
    {
        $daftarOngkir = [];
        $apiGagal = (isset($hasil['status']) && $hasil['status'] === false)
            || (($hasil['meta']['code'] ?? null) !== null && (int) $hasil['meta']['code'] !== 200)
            || (($hasil['rajaongkir']['status']['code'] ?? null) !== null && (int) $hasil['rajaongkir']['status']['code'] !== 200);

        if ($apiGagal) {
            return [];
        }

        if (!empty($hasil['data']) && is_array($hasil['data'])) {
            foreach ($hasil['data'] as $item) {
                $namaKurir = $item['name'] ?? strtoupper((string) ($item['code'] ?? ''));
                $kodeKurir = strtolower((string) ($item['code'] ?? ''));
                $service = $item['service'] ?? '';
                $tarif = (int) ($item['cost'] ?? 0);
                if ($tarif <= 0) {
                    continue;
                }
                $daftarOngkir[] = [
                    'id' => $kodeKurir . '_' . md5($service . ($item['description'] ?? '') . $tarif),
                    'kode' => $kodeKurir,
                    'nama' => $namaKurir,
                    'service' => $service,
                    'deskripsi' => $item['description'] ?? '',
                    'tarif' => $tarif,
                    'estimasi' => $item['etd'] ?? '',
                    'tipe' => 'reguler',
                    'sumber' => 'rajaongkir',
                ];
            }

            return $daftarOngkir;
        }

        foreach ($hasil['rajaongkir']['results'] ?? [] as $kurirData) {
            $namaKurir = $kurirData['name'] ?? '';
            foreach ($kurirData['costs'] ?? [] as $cost) {
                $costDetail = $cost['cost'][0] ?? [];
                $tarif = (int) ($costDetail['value'] ?? 0);
                if ($tarif <= 0) {
                    continue;
                }
                $daftarOngkir[] = [
                    'id' => strtolower(str_replace(' ', '_', $namaKurir)) . '_' . md5(($cost['service'] ?? '') . ($cost['description'] ?? '') . $tarif),
                    'kode' => strtolower((string) ($kurirData['code'] ?? '')),
                    'nama' => $namaKurir,
                    'service' => $cost['service'] ?? '',
                    'deskripsi' => $cost['description'] ?? '',
                    'tarif' => $tarif,
                    'estimasi' => $costDetail['etd'] ?? ($cost['etd'] ?? ''),
                    'tipe' => $cost['type'] ?? 'reguler',
                    'sumber' => 'rajaongkir',
                ];
            }
        }

        return $daftarOngkir;
    }

    /** Koordinat pusat kota (lat, lng) untuk estimasi jarak saat RajaOngkir tidak tersedia. */
    private const KOORDINAT_KOTA = [
        'bandung' => [-6.9175, 107.6191],
        'cimahi' => [-6.8722, 107.5425],
        'jakarta' => [-6.2088, 106.8456],
        'bekasi' => [-6.2383, 106.9756],
        'tangerang' => [-6.1783, 106.6319],
        'depok' => [-6.4025, 106.7942],
        'bogor' => [-6.5971, 106.8060],
        'serang' => [-6.1201, 106.1503],
        'cirebon' => [-6.7063, 108.5570],
        'tasikmalaya' => [-7.3274, 108.2207],
        'semarang' => [-6.9667, 110.4167],
        'yogyakarta' => [-7.7956, 110.3695],
        'jogja' => [-7.7956, 110.3695],
        'sleman' => [-7.7156, 110.3555],
        'bantul' => [-7.8880, 110.3280],
        'solo' => [-7.5755, 110.8243],
        'surakarta' => [-7.5755, 110.8243],
        'surabaya' => [-7.2575, 112.7521],
        'sidoarjo' => [-7.4478, 112.7183],
        'malang' => [-7.9666, 112.6326],
        'kediri' => [-7.8480, 112.0178],
        'jember' => [-8.1845, 113.6681],
        'banyuwangi' => [-8.2192, 114.3691],
        'medan' => [3.5952, 98.6722],
        'aceh' => [5.5483, 95.3238],
        'pekanbaru' => [0.5071, 101.4478],
        'padang' => [-0.9471, 100.4172],
        'jambi' => [-1.6101, 103.6131],
        'palembang' => [-2.9761, 104.7754],
        'lampung' => [-5.3971, 105.2668],
        'batam' => [1.0456, 104.0305],
        'pontianak' => [-0.0263, 109.3425],
        'banjarmasin' => [-3.3186, 114.5944],
        'balikpapan' => [-1.2379, 116.8529],
        'samarinda' => [-0.5022, 117.1537],
        'manado' => [1.4748, 124.8421],
        'makassar' => [-5.1477, 119.4327],
        'bali' => [-8.6705, 115.2126],
        'denpasar' => [-8.6705, 115.2126],
        'mataram' => [-8.5833, 116.1167],
        'kupang' => [-10.1772, 123.6070],
        'ambon' => [-3.6954, 128.1814],
        'jayapura' => [-2.5337, 140.7181],
    ];

    /** Cari koordinat kota dari potongan nama (kota/provinsi); null bila tidak dikenali. */
    private function koordinatDariNama(string ...$teks): ?array
    {
        $gabung = strtolower(implode(' ', $teks));
        if (trim($gabung) === '') {
            return null;
        }

        foreach (self::KOORDINAT_KOTA as $kata => $koordinat) {
            if (str_contains($gabung, $kata)) {
                return $koordinat;
            }
        }

        return null;
    }

    /**
     * Estimasi jarak (km) dari gudang asal (sesuai pengaturan toko) ke tujuan,
     * untuk fallback ongkir berbasis jarak.
     */
    private function estimasiJarakTujuan(
        ?float $latTujuan,
        ?float $lngTujuan,
        string $namaTujuan,
        string $destinationId,
        string $originId,
        ?PengaturanToko $pengaturan = null
    ): float {
        $asal = $this->koordinatDariNama(
            (string) ($pengaturan?->nama_kota ?? ''),
            (string) ($pengaturan?->nama_provinsi ?? '')
        );
        if ($asal === null) {
            Log::warning('Koordinat asal toko tidak dikenali, memakai Bandung', [
                'nama_kota' => $pengaturan?->nama_kota,
            ]);
            $asal = self::KOORDINAT_KOTA['bandung'];
        }
        [$latAsal, $lngAsal] = $asal;

        if ($latTujuan !== null && $lngTujuan !== null) {
            return $this->rajaOngkir->hitungJarakKm($latAsal, $lngAsal, $latTujuan, $lngTujuan);
        }

        if ($destinationId !== '' && $destinationId === $originId) {
            return 8.0;
        }

        $tujuan = $this->koordinatDariNama($namaTujuan);
        if ($tujuan !== null) {
            return $this->rajaOngkir->hitungJarakKm($latAsal, $lngAsal, $tujuan[0], $tujuan[1]);
        }

        Log::warning('Tujuan ongkir tidak dikenali untuk estimasi jarak, memakai 120 km', [
            'destination' => $destinationId,
            'destination_name' => $namaTujuan,
        ]);

        return 120.0;
    }
}
