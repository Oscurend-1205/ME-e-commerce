<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Dilempar model Produk/VarianProduk saat akan dihapus padahal masih dipakai pesanan aktif.
 * Pengaman terakhir untuk SEMUA jalur hapus (API, panel Filament, repeater varian):
 * tanpa ini, rujukan detail_pesanan dikosongkan dan stok tidak bisa dikembalikan
 * ketika pesanan aktif itu dibatalkan.
 */
class ProdukTerpakaiException extends RuntimeException
{
    public function render(Request $request): JsonResponse|false
    {
        if ($request->is('api/*') || $request->expectsJson()) {
            return response()->json([
                'status' => 'gagal',
                'code' => '409',
                'message' => $this->getMessage(),
                'errors' => null,
            ], 409);
        }

        return false;
    }
}
