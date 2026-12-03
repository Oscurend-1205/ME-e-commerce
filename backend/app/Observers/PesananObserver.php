<?php

namespace App\Observers;

use App\Models\Pesanan;
use App\Support\NotifikasiPelanggan;

/**
 * Mengamati semua perubahan pesanan — dari checkout, callback Midtrans, aksi admin Filament,
 * maupun aksi pelanggan — sehingga email transaksi selalu terkirim tanpa perlu diselipkan
 * di setiap controller.
 */
class PesananObserver
{
    /** Status yang memicu email ketika pesanan berpindah ke status tersebut. */
    public const STATUS_DIBERITAHUKAN = [
        'menunggu_verifikasi',
        'dibayar',
        'diproses',
        'dikirim',
        'selesai',
        'dibatalkan',
    ];

    public function saving(Pesanan $pesanan): void
    {
        if ($pesanan->isDirty('status') && $pesanan->status === 'selesai' && !$pesanan->selesai_pada) {
            $pesanan->selesai_pada = now();
        }
    }

    public function created(Pesanan $pesanan): void
    {
        NotifikasiPelanggan::kirim(
            $pesanan,
            $pesanan->status === 'menunggu_verifikasi' ? 'menunggu_verifikasi' : 'dibuat',
        );
    }

    public function updated(Pesanan $pesanan): void
    {
        if ($pesanan->wasChanged('status') && in_array($pesanan->status, self::STATUS_DIBERITAHUKAN, true)) {
            NotifikasiPelanggan::kirim($pesanan, $pesanan->status);
        }
    }
}
