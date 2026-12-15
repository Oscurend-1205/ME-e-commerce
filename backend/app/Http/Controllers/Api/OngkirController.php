<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PengaturanToko;
use App\Services\RajaOngkirService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class OngkirController extends Controller
{
    use ApiResponse;

    protected RajaOngkirService $rajaOngkir;

    public function __construct()
    {
        $this->rajaOngkir = new RajaOngkirService();
    }

    /**
     * POST /api/ongkir - Cek ongkir real-time dari RajaOngkir
     */
    public function cekOngkir(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'origin' => 'nullable|string|max:10',
            'destination' => 'required|string|max:10',
            'weight' => 'required|integer|min:1|max:30000',
            'courier' => 'nullable|string|max:100',
            'destination_lat' => 'nullable|numeric|between:-90,90',
            'destination_lng' => 'nullable|numeric|between:-180,180',
            'destination_name' => 'nullable|string|max:150',
        ], [
            'destination.required' => 'ID kota tujuan wajib diisi.',
            'weight.required' => 'Berat paket (gram) wajib diisi.',
            'weight.integer' => 'Berat harus berupa angka.',
            'weight.min' => 'Berat minimal 1 gram.',
            'weight.max' => 'Berat maksimal 30 kg.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi gagal.', 422, $validator->errors());
        }

        $pengaturan = PengaturanToko::getPengaturan();
        $originId = $request->input('origin') ?: (string) ($pengaturan->kota_id ?: PengaturanToko::KOTA_ID_DEFAULT);
        // Mapping ID lama Sleman (501) ke ID Komerce V1 (31517) jika belum diperbarui di DB
        if ($originId === '501') {
            $originId = '31517';
        }
        $courier = $request->input('courier') ?: (string) ($pengaturan->kurir_aktif ?: 'jne:sicepat:jnt:pos');

        $hasil = $this->rajaOngkir->cekOngkir(
            originId: $originId,
            destinationId: $request->input('destination'),
            weight: (int) $request->input('weight'),
            courier: $courier,
        );

        // Format data hasil ongkir (mendukung Komerce V1 flat `data` dan legacy nested `rajaongkir.results`)
        $daftarOngkir = [];
        $apiGagal = (isset($hasil['status']) && $hasil['status'] === false)
            || (($hasil['meta']['code'] ?? null) !== null && (int) $hasil['meta']['code'] !== 200)
            || (($hasil['rajaongkir']['status']['code'] ?? null) !== null && (int) $hasil['rajaongkir']['status']['code'] !== 200);

        if (!$apiGagal && !empty($hasil['data']) && is_array($hasil['data'])) {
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
                ];
            }
        } elseif (!$apiGagal) {
            $daftarKurir = $hasil['rajaongkir']['results'] ?? [];
            foreach ($daftarKurir as $kurirData) {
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
                    ];
                }
            }
        }

        // Fallback otomatis berbasis jarak (Haversine) bila RajaOngkir API gagal/kosong
        if (empty($daftarOngkir)) {
            $jarakKm = $this->estimasiJarakTujuan(
                latTujuan: $request->input('destination_lat') !== null ? (float) $request->input('destination_lat') : null,
                lngTujuan: $request->input('destination_lng') !== null ? (float) $request->input('destination_lng') : null,
                namaTujuan: (string) ($request->input('destination_name') ?? ''),
                destinationId: (string) $request->input('destination'),
                originId: $originId,
            );

            $daftarOngkir = $this->rajaOngkir->hitungOngkirBerdasarkanJarak(
                jarakKm: $jarakKm,
                weightGram: (int) $request->input('weight'),
                courier: $courier,
            );
        }

        return $this->sukses($daftarOngkir, 'Ongkir berhasil dihitung', 200);
    }

    /**
     * GET /api/kota - Ambil daftar kota/destinasi untuk autocomplete
     */
    public function getKota(Request $request): JsonResponse
    {
        $search = $request->query('search');
        $hasil = $this->rajaOngkir->getKota($search);

        if (isset($hasil['status']) && $hasil['status'] === false) {
            return $this->gagal(
                $hasil['message'] ?? 'Gagal mengambil daftar kota',
                400
            );
        }

        // Format data kota (mendukung Komerce V1 `data` dan legacy `rajaongkir.results`)
        $daftarKota = [];
        if (!empty($hasil['data']) && is_array($hasil['data'])) {
            foreach ($hasil['data'] as $kota) {
                $daftarKota[] = [
                    'id' => (string) ($kota['id'] ?? ''),
                    'label' => $kota['label'] ?? '',
                    'nama' => $kota['city_name'] ?? '',
                    'kecamatan' => $kota['district_name'] ?? '',
                    'kelurahan' => $kota['subdistrict_name'] ?? '',
                    'provinsi' => $kota['province_name'] ?? '',
                    'kode_pos' => $kota['zip_code'] ?? '',
                    'tipe' => '',
                ];
            }
        } else {
            foreach ($hasil['rajaongkir']['results'] ?? [] as $kota) {
                $daftarKota[] = [
                    'id' => (string) ($kota['city_id'] ?? ''),
                    'label' => trim(($kota['type'] ?? '') . ' ' . ($kota['city_name'] ?? '') . ', ' . ($kota['province'] ?? '')),
                    'nama' => $kota['city_name'] ?? '',
                    'kecamatan' => '',
                    'kelurahan' => '',
                    'provinsi' => $kota['province'] ?? '',
                    'kode_pos' => $kota['postal_code'] ?? '',
                    'tipe' => $kota['type'] ?? '',
                ];
            }
        }

        return $this->sukses($daftarKota, 'Daftar kota berhasil diambil', 200);
    }

    /**
     * GET /api/provinsi - Ambil daftar provinsi
     */
    public function getProvinsi(): JsonResponse
    {
        $hasil = $this->rajaOngkir->getProvinsi();

        if (isset($hasil['status']) && $hasil['status'] === false) {
            return $this->gagal(
                $hasil['message'] ?? 'Gagal mengambil daftar provinsi',
                400
            );
        }

        // Format data provinsi
        $daftarProvinsi = [];
        foreach ($hasil['rajaongkir']['results'] ?? [] as $provinsi) {
            $daftarProvinsi[] = [
                'id' => $provinsi['id'],
                'nama' => $provinsi['province'],
            ];
        }

        return $this->sukses($daftarProvinsi, 'Daftar provinsi berhasil diambil', 200);
    }

    /**
     * GET /api/kecamatan - Ambil daftar kecamatan berdasarkan kota
     */
    public function getKecamatan(Request $request): JsonResponse
    {
        $cityId = $request->query('city_id');

        if (empty($cityId)) {
            return $this->gagal('Parameter city_id wajib diisi.', 422);
        }

        $hasil = $this->rajaOngkir->getKecamatan($cityId);

        if (isset($hasil['status']) && $hasil['status'] === false) {
            return $this->gagal(
                $hasil['message'] ?? 'Gagal mengambil daftar kecamatan',
                400
            );
        }

        // Format data kecamatan
        $daftarKecamatan = [];
        foreach ($hasil['rajaongkir']['results'] ?? [] as $kecamatan) {
            $daftarKecamatan[] = [
                'id' => $kecamatan['subdistrict_id'],
                'nama' => $kecamatan['subdistrict_name'],
                'kota' => $kecamatan['city'] ?? '',
                'provinsi' => $kecamatan['province'] ?? '',
                'kode_pos' => $kecamatan['zipcode'] ?? '',
            ];
        }

        return $this->sukses($daftarKecamatan, 'Daftar kecamatan berhasil diambil', 200);
    }

    /**
     * GET /api/pengaturan-toko - Ambil data profil toko dan lokasi gudang/asal pengiriman
     */
    public function getPengaturanToko(): JsonResponse
    {
        $pengaturan = PengaturanToko::getPengaturan();
        return $this->sukses($pengaturan, 'Pengaturan toko berhasil diambil', 200);
    }

    /**
     * Estimasi jarak (km) dari gudang asal ke tujuan untuk fallback ongkir berbasis jarak.
     */
    private function estimasiJarakTujuan(
        ?float $latTujuan,
        ?float $lngTujuan,
        string $namaTujuan,
        string $destinationId,
        string $originId
    ): float {
        // Koordinat asal default (Gudang Toko ME Bandung)
        $latAsal = -6.9175;
        $lngAsal = 107.6191;

        if ($latTujuan !== null && $lngTujuan !== null) {
            return $this->rajaOngkir->hitungJarakKm($latAsal, $lngAsal, $latTujuan, $lngTujuan);
        }

        if ($destinationId !== '' && $destinationId === $originId) {
            return 8.0;
        }

        $lower = strtolower($namaTujuan);
        $koordinatKota = [
            'bandung' => [-6.9175, 107.6191],
            'jakarta' => [-6.2088, 106.8456],
            'bekasi' => [-6.2383, 106.9756],
            'tangerang' => [-6.1783, 106.6319],
            'depok' => [-6.4025, 106.7942],
            'bogor' => [-6.5971, 106.8060],
            'semarang' => [-6.9667, 110.4167],
            'yogyakarta' => [-7.7956, 110.3695],
            'jogja' => [-7.7956, 110.3695],
            'solo' => [-7.5755, 110.8243],
            'surabaya' => [-7.2575, 112.7521],
            'malang' => [-7.9666, 112.6326],
            'medan' => [3.5952, 98.6722],
            'palembang' => [-2.9761, 104.7754],
            'makassar' => [-5.1477, 119.4327],
            'bali' => [-8.6705, 115.2126],
            'denpasar' => [-8.6705, 115.2126],
        ];

        foreach ($koordinatKota as $kata => [$lat, $lng]) {
            if (str_contains($lower, $kata)) {
                return $this->rajaOngkir->hitungJarakKm($latAsal, $lngAsal, $lat, $lng);
            }
        }

        return 120.0;
    }
}
