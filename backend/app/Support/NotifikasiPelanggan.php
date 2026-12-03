<?php

namespace App\Support;

use App\Mail\NotifikasiPesananMail;
use App\Models\Pesanan;
use App\Models\ReturPesanan;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Titik tunggal pengiriman notifikasi transaksi ke pelanggan.
 * Kegagalan kirim tidak boleh menggagalkan alur pesanan, jadi hanya dicatat ke log.
 * (Kanal push/FCM dapat ditambahkan di sini setelah proyek Firebase tersedia.)
 */
class NotifikasiPelanggan
{
    public static function kirim(Pesanan $pesanan, string $jenis, ?ReturPesanan $retur = null): void
    {
        $pelanggan = $pesanan->pelanggan()->first();
        $email = $pelanggan?->email;

        if (!$email || $pelanggan->sudahDihapus() || str_ends_with($email, '.invalid')) {
            return;
        }

        try {
            Mail::to($email)->send(new NotifikasiPesananMail($pesanan, $jenis, $retur));
        } catch (\Throwable $e) {
            Log::warning('Gagal mengirim email notifikasi pesanan', [
                'pesanan_id' => $pesanan->id,
                'jenis' => $jenis,
                'galat' => $e->getMessage(),
            ]);
        }
    }
}
