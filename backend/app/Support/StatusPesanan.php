<?php

namespace App\Support;

/**
 * Label & warna badge status pesanan — satu sumber untuk tabel, filter, dan widget admin.
 * Alur perpindahan status yang sah tetap di Pesanan::TRANSISI_SAH.
 */
final class StatusPesanan
{
    public const LABEL = [
        'menunggu_pembayaran' => 'Menunggu Pembayaran',
        'menunggu_verifikasi' => 'Menunggu Verifikasi (COD)',
        'menunggu_konfirmasi' => 'Menunggu Konfirmasi',
        'dibayar' => 'Dibayar',
        'diproses' => 'Diproses',
        'dikirim' => 'Dikirim',
        'selesai' => 'Selesai',
        'dibatalkan' => 'Dibatalkan',
    ];

    public const WARNA = [
        'menunggu_pembayaran' => 'warning',
        'menunggu_verifikasi' => 'warning',
        'menunggu_konfirmasi' => 'info',
        'dibayar' => 'primary',
        'diproses' => 'info',
        'dikirim' => 'primary',
        'selesai' => 'success',
        'dibatalkan' => 'danger',
    ];

    /** Status yang menunggu tindakan admin (dipakai badge menu & dashboard). */
    public const PERLU_TINDAKAN = ['menunggu_verifikasi', 'menunggu_konfirmasi', 'dibayar', 'diproses'];

    /** Status yang dihitung sebagai pendapatan (pembayaran sudah diterima / pesanan berjalan). */
    public const DIHITUNG_PENDAPATAN = ['dibayar', 'diproses', 'dikirim', 'selesai'];

    public static function label(?string $status): string
    {
        return self::LABEL[$status] ?? (string) $status;
    }

    public static function warna(?string $status): string
    {
        return self::WARNA[$status] ?? 'gray';
    }
}
