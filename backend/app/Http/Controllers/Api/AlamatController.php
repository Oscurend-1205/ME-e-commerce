<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AlamatPelanggan;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

/**
 * Buku alamat pelanggan — sumber tunggal alamat untuk halaman Akun dan Checkout.
 */
class AlamatController extends Controller
{
    use ApiResponse;

    private const BATAS_ALAMAT = 20;

    private function pelangganId(Request $request): int
    {
        return (int) $request->input('pelanggan_id', 0);
    }

    private function aturan(bool $wajib = true): array
    {
        $req = $wajib ? 'required' : 'sometimes|required';

        return [
            'label' => 'nullable|string|max:50',
            'nama_penerima' => "{$req}|string|max:255",
            'telepon' => "{$req}|string|max:30",
            'alamat' => "{$req}|string|max:1000",
            'catatan' => 'nullable|string|max:500',
            // Wajib: ID destinasi RajaOngkir dipakai untuk menghitung ongkir sesuai alamat
            'kota_id' => ($wajib ? 'required' : 'sometimes|required') . '|string|max:20',
            'kota_nama' => 'nullable|string|max:255',
            'desa' => 'nullable|string|max:255',
            'kecamatan' => 'nullable|string|max:255',
            'provinsi_nama' => 'nullable|string|max:255',
            'kode_pos' => 'nullable|string|max:10',
            'latitude' => 'nullable|numeric|between:-90,90',
            'longitude' => 'nullable|numeric|between:-180,180',
            'utama' => 'nullable|boolean',
        ];
    }

    private const PESAN = [
        'nama_penerima.required' => 'Nama penerima wajib diisi.',
        'telepon.required' => 'Nomor telepon penerima wajib diisi.',
        'alamat.required' => 'Alamat lengkap wajib diisi.',
        'kota_id.required' => 'Kota/kecamatan tujuan wajib dipilih agar ongkir dapat dihitung.',
    ];

    private function cariMilik(Request $request, int $id): ?AlamatPelanggan
    {
        return AlamatPelanggan::where('pelanggan_id', $this->pelangganId($request))->find($id);
    }

    private function daftar(int $pelangganId): array
    {
        return AlamatPelanggan::where('pelanggan_id', $pelangganId)
            ->orderByDesc('utama')
            ->orderBy('id')
            ->get()
            ->map(fn (AlamatPelanggan $a) => $a->format())
            ->all();
    }

    private function jadikanSatuSatunyaUtama(AlamatPelanggan $alamat): void
    {
        AlamatPelanggan::where('pelanggan_id', $alamat->pelanggan_id)
            ->where('id', '!=', $alamat->id)
            ->where('utama', true)
            ->update(['utama' => false]);

        if (!$alamat->utama) {
            $alamat->update(['utama' => true]);
        }
    }

    /** GET /api/alamat */
    public function index(Request $request): JsonResponse
    {
        return $this->sukses($this->daftar($this->pelangganId($request)), 'Daftar alamat berhasil diambil', 200);
    }

    /** POST /api/alamat */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), $this->aturan(), self::PESAN);
        if ($validator->fails()) {
            return $this->gagal('Validasi alamat gagal.', 422, $validator->errors());
        }

        $pelangganId = $this->pelangganId($request);
        $jumlah = AlamatPelanggan::where('pelanggan_id', $pelangganId)->count();
        if ($jumlah >= self::BATAS_ALAMAT) {
            return $this->gagal('Buku alamat maksimal ' . self::BATAS_ALAMAT . ' alamat. Hapus alamat lama terlebih dahulu.', 422);
        }

        $alamat = DB::transaction(function () use ($validator, $pelangganId, $jumlah) {
            $data = $validator->validated();
            $data['pelanggan_id'] = $pelangganId;
            $data['label'] = $data['label'] ?? 'Rumah';
            // Alamat pertama otomatis menjadi alamat utama
            $data['utama'] = $jumlah === 0 || (bool) ($data['utama'] ?? false);

            $alamat = AlamatPelanggan::create($data);
            if ($alamat->utama) {
                $this->jadikanSatuSatunyaUtama($alamat);
            }

            return $alamat;
        });

        return $this->sukses($alamat->fresh()->format(), 'Alamat berhasil disimpan', 201);
    }

    /** PUT /api/alamat/{id} */
    public function update(Request $request, int $id): JsonResponse
    {
        $alamat = $this->cariMilik($request, $id);
        if (!$alamat) {
            return $this->gagal('Alamat tidak ditemukan.', 404);
        }

        $validator = Validator::make($request->all(), $this->aturan(false), self::PESAN);
        if ($validator->fails()) {
            return $this->gagal('Validasi alamat gagal.', 422, $validator->errors());
        }

        DB::transaction(function () use ($alamat, $validator) {
            $data = $validator->validated();
            $jadikanUtama = (bool) ($data['utama'] ?? false);
            // Status utama hanya dipindah lewat jadikanUtama/hapus, agar selalu ada satu alamat utama
            unset($data['utama']);
            $alamat->update($data);
            if ($jadikanUtama) {
                $this->jadikanSatuSatunyaUtama($alamat);
            }
        });

        return $this->sukses($alamat->fresh()->format(), 'Alamat berhasil diperbarui', 200);
    }

    /** PATCH /api/alamat/{id}/utama */
    public function jadikanUtama(Request $request, int $id): JsonResponse
    {
        $alamat = $this->cariMilik($request, $id);
        if (!$alamat) {
            return $this->gagal('Alamat tidak ditemukan.', 404);
        }

        DB::transaction(fn () => $this->jadikanSatuSatunyaUtama($alamat));

        return $this->sukses($this->daftar($alamat->pelanggan_id), 'Alamat utama berhasil diubah', 200);
    }

    /** DELETE /api/alamat/{id} */
    public function destroy(Request $request, int $id): JsonResponse
    {
        $alamat = $this->cariMilik($request, $id);
        if (!$alamat) {
            return $this->gagal('Alamat tidak ditemukan.', 404);
        }

        $pelangganId = $alamat->pelanggan_id;
        DB::transaction(function () use ($alamat, $pelangganId) {
            $wasUtama = $alamat->utama;
            $alamat->delete();
            if ($wasUtama) {
                $pengganti = AlamatPelanggan::where('pelanggan_id', $pelangganId)->orderBy('id')->first();
                $pengganti?->update(['utama' => true]);
            }
        });

        return $this->sukses($this->daftar($pelangganId), 'Alamat berhasil dihapus', 200);
    }
}
