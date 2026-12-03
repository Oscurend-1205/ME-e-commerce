<?php

namespace App\Models;

use App\Observers\ReturPesananObserver;
use Illuminate\Database\Eloquent\Attributes\ObservedBy;
use Illuminate\Database\Eloquent\Model;

#[ObservedBy(ReturPesananObserver::class)]
class ReturPesanan extends Model
{
    protected $table = 'retur_pesanan';

    /** Batas hari setelah pesanan selesai untuk mengajukan retur. */
    public const BATAS_HARI = 7;

    public const ALASAN = [
        'ukuran_tidak_sesuai' => 'Ukuran tidak sesuai',
        'barang_rusak' => 'Barang rusak / cacat',
        'barang_salah' => 'Barang yang diterima salah',
        'tidak_sesuai_deskripsi' => 'Tidak sesuai deskripsi / foto',
        'lainnya' => 'Lainnya',
    ];

    public const STATUS = [
        'diajukan' => 'Diajukan',
        'disetujui' => 'Disetujui — kirim barang kembali',
        'ditolak' => 'Ditolak',
        'barang_diterima' => 'Barang diterima toko',
        'dana_dikembalikan' => 'Dana dikembalikan',
    ];

    /** Warna badge status retur di panel admin. */
    public const WARNA = [
        'diajukan' => 'warning',
        'disetujui' => 'info',
        'barang_diterima' => 'primary',
        'dana_dikembalikan' => 'success',
        'ditolak' => 'danger',
    ];

    /**
     * Alur status retur yang sah:
     * diajukan -> disetujui | ditolak; disetujui -> barang_diterima; barang_diterima -> dana_dikembalikan.
     */
    public const TRANSISI_SAH = [
        'diajukan' => ['disetujui', 'ditolak'],
        'disetujui' => ['barang_diterima'],
        'barang_diterima' => ['dana_dikembalikan'],
        'ditolak' => [],
        'dana_dikembalikan' => [],
    ];

    protected $fillable = [
        'pesanan_id',
        'pelanggan_id',
        'alasan',
        'keterangan',
        'nama_bank',
        'nomor_rekening',
        'nama_pemilik_rekening',
        'status',
        'catatan_admin',
        'jumlah_refund',
        'diputuskan_pada',
        'barang_diterima_pada',
        'dana_dikembalikan_pada',
    ];

    protected $casts = [
        'jumlah_refund' => 'integer',
        'diputuskan_pada' => 'datetime',
        'barang_diterima_pada' => 'datetime',
        'dana_dikembalikan_pada' => 'datetime',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }

    public function pelanggan()
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function bolehPindahKe(string $tujuan): bool
    {
        return in_array($tujuan, self::TRANSISI_SAH[$this->status] ?? [], true);
    }

    /**
     * Pindahkan status retur (dipakai aksi admin). Melempar \DomainException bila transisi tidak sah.
     * - barang_diterima: stok seluruh item pesanan dikembalikan ke katalog.
     * - dana_dikembalikan: wajib jumlah refund 1..total pesanan.
     */
    public function pindahStatus(string $tujuan, ?string $catatan = null, ?int $jumlahRefund = null): void
    {
        \Illuminate\Support\Facades\DB::transaction(function () use ($tujuan, $catatan, $jumlahRefund) {
            $retur = self::lockForUpdate()->findOrFail($this->id);

            if (!$retur->bolehPindahKe($tujuan)) {
                throw new \DomainException(
                    "Retur berstatus '" . (self::STATUS[$retur->status] ?? $retur->status) . "' tidak dapat diubah ke '" . (self::STATUS[$tujuan] ?? $tujuan) . "'."
                );
            }

            if ($tujuan === 'ditolak' && blank($catatan)) {
                throw new \DomainException('Alasan penolakan wajib diisi.');
            }

            $data = ['status' => $tujuan];
            if ($catatan !== null && trim($catatan) !== '') {
                $data['catatan_admin'] = trim($catatan);
            }

            match ($tujuan) {
                'disetujui', 'ditolak' => $data['diputuskan_pada'] = now(),
                'barang_diterima' => $data['barang_diterima_pada'] = now(),
                'dana_dikembalikan' => $data['dana_dikembalikan_pada'] = now(),
                default => null,
            };

            if ($tujuan === 'barang_diterima') {
                $retur->pesanan->kembalikanStok();
            }

            if ($tujuan === 'dana_dikembalikan') {
                $total = (int) $retur->pesanan->total;
                if ($jumlahRefund === null || $jumlahRefund < 1 || $jumlahRefund > $total) {
                    throw new \DomainException('Jumlah refund harus antara Rp 1 dan total pesanan (Rp ' . number_format($total, 0, ',', '.') . ').');
                }
                $data['jumlah_refund'] = $jumlahRefund;
            }

            $retur->update($data);
            $this->setRawAttributes($retur->getAttributes(), true);
        });
    }

    /** Nomor rekening disamarkan untuk respons API (hanya 4 digit terakhir). */
    public function rekeningTersamar(): string
    {
        $nomor = (string) $this->nomor_rekening;

        return str_repeat('•', max(0, strlen($nomor) - 4)) . substr($nomor, -4);
    }

    public function format(): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'status_label' => self::STATUS[$this->status] ?? $this->status,
            'alasan' => $this->alasan,
            'alasan_label' => self::ALASAN[$this->alasan] ?? $this->alasan,
            'keterangan' => $this->keterangan,
            'nama_bank' => $this->nama_bank,
            'nomor_rekening' => $this->rekeningTersamar(),
            'nama_pemilik_rekening' => $this->nama_pemilik_rekening,
            'catatan_admin' => $this->catatan_admin,
            'jumlah_refund' => $this->jumlah_refund,
            'diajukan_pada' => $this->created_at?->format('Y-m-d H:i:s'),
            'diputuskan_pada' => $this->diputuskan_pada?->format('Y-m-d H:i:s'),
            'barang_diterima_pada' => $this->barang_diterima_pada?->format('Y-m-d H:i:s'),
            'dana_dikembalikan_pada' => $this->dana_dikembalikan_pada?->format('Y-m-d H:i:s'),
        ];
    }
}
