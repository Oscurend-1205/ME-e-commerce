<?php

namespace App\Http\Middleware;

use App\Models\Pelanggan;
use App\Support\Keamanan;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Middleware autentikasi pelanggan via Bearer token.
 * Token di database disimpan sebagai hash SHA-256 dan punya masa berlaku.
 * Objek Pelanggan disuntikkan ke request agar controller dapat mengaksesnya.
 */
class AuthenticatePelanggan
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        $pelanggan = null;

        if (!empty($token)) {
            $pelanggan = Pelanggan::where('api_token', Pelanggan::hashToken($token))->first();

            if (!$pelanggan || $pelanggan->tokenKedaluwarsa()) {
                return $this->tolak('Token tidak valid atau sesi telah berakhir. Silakan login kembali.');
            }
        } elseif (Keamanan::idStatisDiizinkan()) {
            // Mode identitas statis (PRD UTS) — hanya untuk pengembangan lokal/test,
            // tidak pernah aktif di produksi.
            $idStatis = $request->header('X-Pelanggan-Id') ?: $request->query('pelanggan_id');
            if ($idStatis && is_numeric($idStatis)) {
                $pelanggan = Pelanggan::find((int) $idStatis);
            }
        }

        if (!$pelanggan || $pelanggan->sudahDihapus()) {
            return $this->tolak('Token autentikasi tidak ditemukan. Silakan login terlebih dahulu.');
        }

        // Suntikkan pelanggan & pelanggan_id ke request agar controller tinggal pakai.
        // merge() menimpa pelanggan_id kiriman klien, jadi nilainya selalu dari hasil autentikasi.
        $request->attributes->set('pelanggan', $pelanggan);
        $request->merge(['pelanggan_id' => $pelanggan->id]);

        return $next($request);
    }

    private function tolak(string $pesan): Response
    {
        return response()->json([
            'status' => 'gagal',
            'code' => '401',
            'message' => $pesan,
            'errors' => null,
        ], 401);
    }
}
