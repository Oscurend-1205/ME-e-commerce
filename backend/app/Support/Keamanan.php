<?php

namespace App\Support;

/**
 * Satu-satunya tempat keputusan "mode longgar" API.
 *
 * MODE_UTS=true menyalakan semua kelonggaran yang diwajibkan dokumen tugas UTS
 * (identitas statis, CRUD produk dari Flutter, simulasi pembayaran) agar penguji
 * bisa langsung mencoba. Di APP_ENV=production semua kelonggaran SELALU mati.
 */
class Keamanan
{
    public static function produksi(): bool
    {
        return app()->isProduction();
    }

    public static function modeUts(): bool
    {
        return !self::produksi() && (bool) config('keamanan.mode_uts');
    }

    /** Header X-Pelanggan-Id / ?pelanggan_id= diterima tanpa token. */
    public static function idStatisDiizinkan(): bool
    {
        return self::modeUts() || (!self::produksi() && (bool) config('keamanan.izinkan_id_statis'));
    }

    /** Pelanggan boleh menandai pesanannya 'dibayar' (tombol SIMULASI). */
    public static function simulasiBayarDiizinkan(): bool
    {
        return self::modeUts() || (!self::produksi() && (bool) config('keamanan.izinkan_simulasi_bayar'));
    }

    /** POST/PUT/DELETE /api/produk tanpa X-Admin-Key (halaman Kelola Produk di Flutter). */
    public static function tulisProdukTanpaKunci(): bool
    {
        return self::modeUts();
    }
}
