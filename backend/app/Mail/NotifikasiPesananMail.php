<?php

namespace App\Mail;

use App\Models\Pesanan;
use App\Models\ReturPesanan;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * Email transaksi untuk pelanggan: pesanan dibuat, status berubah, dan progres retur.
 * Dikirim lewat antrean (setelah transaksi DB commit) agar tidak memperlambat respons API.
 */
class NotifikasiPesananMail extends Mailable implements ShouldQueue
{
    use Queueable, SerializesModels;

    /** Judul & isi per jenis kejadian. */
    public const PESAN = [
        'dibuat' => ['Pesanan Diterima', 'Terima kasih, pesanan Anda sudah kami terima. Selesaikan pembayaran agar pesanan segera diproses.'],
        'menunggu_verifikasi' => ['Pesanan COD Diterima', 'Pesanan bayar di tempat (COD) Anda sudah kami terima dan sedang menunggu verifikasi admin.'],
        'dibayar' => ['Pembayaran Berhasil', 'Pembayaran Anda sudah kami terima. Pesanan akan segera dikemas.'],
        'diproses' => ['Pesanan Sedang Dikemas', 'Pesanan Anda sedang dikemas oleh tim atelier kami.'],
        'dikirim' => ['Pesanan Dikirim', 'Pesanan Anda sudah diserahkan ke kurir.'],
        'selesai' => ['Pesanan Selesai', 'Pesanan Anda telah selesai. Terima kasih telah berbelanja. Retur dapat diajukan dalam 7 hari bila ada kendala.'],
        'dibatalkan' => ['Pesanan Dibatalkan', 'Pesanan Anda telah dibatalkan. Bila sudah membayar, dana akan dikembalikan sesuai ketentuan metode pembayaran.'],
        'retur_diajukan' => ['Pengajuan Retur Diterima', 'Pengajuan retur Anda sudah kami terima dan akan ditinjau dalam 1–2 hari kerja.'],
        'retur_disetujui' => ['Retur Disetujui', 'Pengajuan retur Anda disetujui. Kirim kembali barang ke alamat toko dan simpan bukti pengirimannya.'],
        'retur_ditolak' => ['Retur Ditolak', 'Mohon maaf, pengajuan retur Anda tidak dapat kami setujui.'],
        'retur_barang_diterima' => ['Barang Retur Diterima', 'Barang retur sudah kami terima dan sedang diperiksa. Dana akan segera dikembalikan.'],
        'retur_dana_dikembalikan' => ['Dana Retur Dikembalikan', 'Dana retur sudah kami transfer ke rekening Anda.'],
    ];

    public function __construct(
        public Pesanan $pesanan,
        public string $jenis,
        public ?ReturPesanan $retur = null,
    ) {
        $this->afterCommit();
    }

    public function judul(): string
    {
        return self::PESAN[$this->jenis][0] ?? 'Pembaruan Pesanan';
    }

    public function isi(): string
    {
        return self::PESAN[$this->jenis][1] ?? 'Ada pembaruan pada pesanan Anda.';
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: $this->judul() . ' #' . $this->pesanan->nomor_pesanan . ' — ' . config('app.name'),
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.notifikasi-pesanan',
            text: 'emails.notifikasi-pesanan-teks',
            with: [
                'judul' => $this->judul(),
                'isi' => $this->isi(),
                'namaPelanggan' => $this->pesanan->pelanggan?->nama ?? $this->pesanan->nama_penerima,
                'statusRetur' => $this->retur ? (ReturPesanan::STATUS[$this->retur->status] ?? $this->retur->status) : null,
            ],
        );
    }
}
