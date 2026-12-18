<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class RajaOngkirService
{
    private string $apiKey;
    private string $baseUrl = 'https://rajaongkir.komerce.id/api/v1';

    public function __construct()
    {
        $this->apiKey = (string) config('services.rajaongkir.api_key', env('RAJAONGKIR_API_KEY', ''));
    }

    /**
     * Cek ongkir dari origin ke destination (RajaOngkir Komerce V1)
     */
    public function cekOngkir(
        string $originId,
        string $destinationId,
        int $weight = 1000,
        string $courier = 'jne:sicepat:jnt:pos'
    ): array {
        try {
            // Komerce API menggunakan pemisah titik dua (:) untuk multi-kurir
            $courierFormatted = str_replace(',', ':', strtolower(trim($courier)));

            $response = Http::asForm()->withHeaders([
                'key' => $this->apiKey,
            ])->timeout(12)->post("{$this->baseUrl}/calculate/domestic-cost", [
                'origin' => $originId,
                'destination' => $destinationId,
                'weight' => max(1, $weight),
                'courier' => $courierFormatted,
            ]);

            if ($response->successful()) {
                return $response->json();
            }

            // Catat isi respons error agar penyebab kegagalan (key, origin, tujuan, kurir) terlihat di log.
            Log::warning('RajaOngkir cekOngkir gagal', [
                'status' => $response->status(),
                'body' => mb_substr((string) $response->body(), 0, 500),
                'origin' => $originId,
                'destination' => $destinationId,
                'weight' => $weight,
                'courier' => $courierFormatted,
            ]);

            return [
                'status' => false,
                'message' => 'Gagal menghubungi RajaOngkir: ' . $response->status(),
            ];
        } catch (\Exception $e) {
            Log::error('RajaOngkir cekOngkir error: ' . $e->getMessage(), [
                'origin' => $originId,
                'destination' => $destinationId,
            ]);

            return [
                'status' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ];
        }
    }

    /**
     * Ambil daftar destinasi/kota (RajaOngkir Komerce V1)
     */
    public function getKota(?string $search = null): array
    {
        try {
            $kataKunci = trim((string) $search);
            if ($kataKunci === '') {
                $kataKunci = 'jakarta';
            }

            $response = Http::withHeaders([
                'key' => $this->apiKey,
            ])->timeout(10)->get("{$this->baseUrl}/destination/domestic-destination", [
                'search' => $kataKunci,
                'limit' => 30,
                'offset' => 0,
            ]);

            if ($response->successful()) {
                return $response->json();
            }

            Log::warning('RajaOngkir getKota gagal', [
                'status' => $response->status(),
                'body' => mb_substr((string) $response->body(), 0, 500),
                'search' => $kataKunci,
                'api_key_terisi' => $this->apiKey !== '',
            ]);

            return [
                'status' => false,
                'message' => 'Gagal mengambil daftar kota (kode ' . $response->status() . ')',
            ];
        } catch (\Exception $e) {
            Log::error('RajaOngkir getKota error: ' . $e->getMessage());

            return [
                'status' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ];
        }
    }

    /**
     * Ambil daftar provinsi
     *
     * @return array
     */
    public function getProvinsi(): array
    {
        try {
            $response = Http::withHeaders([
                'key' => $this->apiKey,
            ])->get("{$this->baseUrl}/province");

            if ($response->successful()) {
                return $response->json();
            }

            return [
                'status' => false,
                'message' => 'Gagal mengambil daftar provinsi',
            ];
        } catch (\Exception $e) {
            return [
                'status' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ];
        }
    }

    /**
     * Ambil daftar kecamatan
     *
     * @param string $cityId - ID kota
     * @return array
     */
    public function getKecamatan(string $cityId): array
    {
        try {
            $response = Http::withHeaders([
                'key' => $this->apiKey,
            ])->get("{$this->baseUrl}/subdistrict", [
                'city' => $cityId,
            ]);

            if ($response->successful()) {
                return $response->json();
            }

            return [
                'status' => false,
                'message' => 'Gagal mengambil daftar kecamatan',
            ];
        } catch (\Exception $e) {
            return [
                'status' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ];
        }
    }

    /**
     * Hitung jarak Haversine (km) antara dua koordinat.
     */
    public function hitungJarakKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earthRadius = 6371.0;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);

        $a = sin($dLat / 2) * sin($dLat / 2)
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2))
            * sin($dLng / 2) * sin($dLng / 2);

        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return round($earthRadius * $c, 1);
    }

    /**
     * Hasilkan daftar ongkir berbasis jarak (km) dan berat (kg) saat API eksternal
     * tidak tersedia atau tidak mengembalikan hasil.
     */
    public function hitungOngkirBerdasarkanJarak(
        float $jarakKm,
        int $weightGram = 1000,
        string $courier = 'jne:sicepat:jnt:pos'
    ): array {
        $beratKg = max(1, (int) ceil($weightGram / 1000));
        $jarakEfektif = max(1.0, $jarakKm);

        $dasarReguler = (int) (round((8000 + ($jarakEfektif * 140)) / 1000) * 1000) * $beratKg;
        $dasarReguler = max(8000, min($dasarReguler, 250000));

        $estimasiHari = match (true) {
            $jarakEfektif <= 30 => '1-2 hari',
            $jarakEfektif <= 200 => '2-3 hari',
            $jarakEfektif <= 600 => '3-4 hari',
            default => '4-6 hari',
        };

        $katalog = [
            'jne' => [
                ['nama' => 'JNE', 'service' => 'REG', 'deskripsi' => "Layanan Reguler (~{$jarakEfektif} km)", 'pengali' => 1.0, 'etd' => $estimasiHari, 'tipe' => 'reguler'],
                ['nama' => 'JNE', 'service' => 'YES', 'deskripsi' => "Yakin Esok Sampai (~{$jarakEfektif} km)", 'pengali' => 1.55, 'etd' => '1 hari', 'tipe' => 'ekspres'],
            ],
            'sicepat' => [
                ['nama' => 'SiCepat', 'service' => 'REG', 'deskripsi' => "SiCepat Reguler (~{$jarakEfektif} km)", 'pengali' => 0.95, 'etd' => $estimasiHari, 'tipe' => 'reguler'],
                ['nama' => 'SiCepat', 'service' => 'BEST', 'deskripsi' => "Besok Sampai Tujuan (~{$jarakEfektif} km)", 'pengali' => 1.45, 'etd' => '1 hari', 'tipe' => 'ekspres'],
            ],
            'jnt' => [
                ['nama' => 'J&T Express', 'service' => 'EZ', 'deskripsi' => "J&T Reguler (~{$jarakEfektif} km)", 'pengali' => 1.0, 'etd' => $estimasiHari, 'tipe' => 'reguler'],
            ],
            'pos' => [
                ['nama' => 'POS Indonesia', 'service' => 'Pos Reguler', 'deskripsi' => "Pos Kilat Khusus (~{$jarakEfektif} km)", 'pengali' => 0.9, 'etd' => $estimasiHari, 'tipe' => 'reguler'],
            ],
        ];

        $kodeDiminta = array_filter(array_map('trim', explode(':', strtolower(str_replace(',', ':', $courier)))));
        if (empty($kodeDiminta)) {
            $kodeDiminta = array_keys($katalog);
        }

        $hasil = [];
        foreach ($kodeDiminta as $kode) {
            foreach ($katalog[$kode] ?? [] as $layanan) {
                $tarif = (int) (round(($dasarReguler * $layanan['pengali']) / 1000) * 1000);
                $hasil[] = [
                    'id' => "{$kode}_" . strtolower(str_replace(' ', '_', $layanan['service'])) . "_{$tarif}",
                    'kode' => $kode,
                    'nama' => $layanan['nama'],
                    'service' => $layanan['service'],
                    'deskripsi' => $layanan['deskripsi'],
                    'tarif' => $tarif,
                    'estimasi' => $layanan['etd'],
                    'tipe' => $layanan['tipe'],
                    'jarak_km' => $jarakEfektif,
                    'sumber' => 'estimasi',
                ];
            }
        }

        return $hasil;
    }
}
