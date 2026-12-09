<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;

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

            return [
                'status' => false,
                'message' => 'Gagal menghubungi RajaOngkir: ' . $response->status(),
            ];
        } catch (\Exception $e) {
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

            return [
                'status' => false,
                'message' => 'Gagal mengambil daftar kota',
            ];
        } catch (\Exception $e) {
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
}
