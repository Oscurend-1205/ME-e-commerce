<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Favorit;
use App\Models\Produk;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

/**
 * Favorit (wishlist) per akun pelanggan. Aplikasi menyimpan ID produk saja;
 * data produk diambil dari katalog.
 */
class FavoritController extends Controller
{
    use ApiResponse;

    protected function getPelangganId(Request $request): int
    {
        return (int) $request->input('pelanggan_id', 0);
    }

    /** @return array<int, int> */
    protected function daftarId(int $pelangganId): array
    {
        return Favorit::where('pelanggan_id', $pelangganId)
            ->orderByDesc('id')
            ->pluck('produk_id')
            ->map(fn ($id) => (int) $id)
            ->all();
    }

    /**
     * GET /api/favorit — ID produk favorit milik pelanggan.
     */
    public function index(Request $request): JsonResponse
    {
        return $this->sukses(
            ['produk_ids' => $this->daftarId($this->getPelangganId($request))],
            'Daftar favorit berhasil diambil',
            200
        );
    }

    /**
     * POST /api/favorit/sinkron — Gabungkan favorit lokal perangkat ke akun.
     * Mengembalikan daftar gabungan sehingga semua perangkat sama.
     */
    public function sinkron(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'produk_ids' => 'present|array|max:500',
            'produk_ids.*' => 'integer',
        ]);
        if ($validator->fails()) {
            return $this->gagal('Validasi favorit gagal.', 422, $validator->errors());
        }

        $pelangganId = $this->getPelangganId($request);
        $ada = Produk::whereIn('id', $request->input('produk_ids'))->pluck('id');

        foreach ($ada as $produkId) {
            Favorit::firstOrCreate(['pelanggan_id' => $pelangganId, 'produk_id' => $produkId]);
        }

        return $this->sukses(
            ['produk_ids' => $this->daftarId($pelangganId)],
            'Favorit berhasil disinkronkan',
            200
        );
    }

    /**
     * POST /api/favorit/{produkId} — Tambah ke favorit (idempoten).
     */
    public function store(Request $request, int $produkId): JsonResponse
    {
        if (!Produk::whereKey($produkId)->exists()) {
            return $this->gagal('Produk tidak ditemukan.', 404);
        }

        Favorit::firstOrCreate([
            'pelanggan_id' => $this->getPelangganId($request),
            'produk_id' => $produkId,
        ]);

        return $this->sukses(['produk_id' => $produkId], 'Ditambahkan ke favorit', 201);
    }

    /**
     * DELETE /api/favorit/{produkId} — Hapus dari favorit (idempoten).
     */
    public function destroy(Request $request, int $produkId): JsonResponse
    {
        Favorit::where('pelanggan_id', $this->getPelangganId($request))
            ->where('produk_id', $produkId)
            ->delete();

        return $this->sukses(['produk_id' => $produkId], 'Dihapus dari favorit', 200);
    }
}
