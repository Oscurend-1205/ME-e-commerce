<?php

namespace App\Http\Middleware;

use App\Support\Keamanan;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Melindungi endpoint tulis milik admin (POST/PUT/DELETE /api/produk).
 * Klien wajib mengirim header X-Admin-Key yang sama dengan KUNCI_API_ADMIN.
 * Bila KUNCI_API_ADMIN kosong, semua permintaan ditolak (kelola produk via panel Filament).
 */
class AuthenticateAdminApi
{
    public function handle(Request $request, Closure $next): Response
    {
        // MODE_UTS: halaman Kelola Produk di Flutter wajib bisa memakai CRUD produk.
        if (Keamanan::tulisProdukTanpaKunci()) {
            return $next($request);
        }

        $kunciServer = (string) config('keamanan.kunci_api_admin');
        $kunciKlien = (string) $request->header('X-Admin-Key');

        if ($kunciServer === '' || $kunciKlien === '' || !hash_equals($kunciServer, $kunciKlien)) {
            return response()->json([
                'status' => 'gagal',
                'code' => '403',
                'message' => 'Akses ditolak: endpoint ini khusus admin. Kelola produk melalui panel admin.',
                'errors' => null,
            ], 403);
        }

        return $next($request);
    }
}
