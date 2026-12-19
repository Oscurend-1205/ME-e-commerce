<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PengaturanToko;
use App\Services\PenghitungOngkir;
use App\Services\RajaOngkirService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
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

        $daftarOngkir = app(PenghitungOngkir::class)->opsi(
            destinationId: (string) $request->input('destination'),
            weight: (int) $request->input('weight'),
            originInput: $request->input('origin'),
            courierInput: $request->input('courier'),
            latTujuan: $request->input('destination_lat') !== null ? (float) $request->input('destination_lat') : null,
            lngTujuan: $request->input('destination_lng') !== null ? (float) $request->input('destination_lng') : null,
            namaTujuan: (string) ($request->input('destination_name') ?? ''),
        );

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
        if (blank($pengaturan->tentang_kami_md)) {
            $pengaturan->tentang_kami_md = PengaturanToko::tentangKamiDefaultMd();
        }
        return $this->sukses($pengaturan, 'Pengaturan toko berhasil diambil', 200);
    }
}
