<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TransaksiMePay extends Model
{
    public const JENIS_TOPUP = 'topup';
    public const JENIS_PEMBAYARAN = 'pembayaran';
    public const JENIS_REFUND = 'refund';
    public const JENIS_PENYESUAIAN = 'penyesuaian';

    public const STATUS_MENUNGGU = 'menunggu';
    public const STATUS_BERHASIL = 'berhasil';
    public const STATUS_GAGAL = 'gagal';
    public const STATUS_KEDALUWARSA = 'kedaluwarsa';

    protected $table = 'transaksi_me_pay';

    protected $fillable = [
        'pelanggan_id',
        'pesanan_id',
        'jenis',
        'arah',
        'status',
        'nominal',
        'saldo_sesudah',
        'referensi',
        'metode',
        'keterangan',
        'payload',
        'kedaluwarsa_pada',
    ];

    protected $casts = [
        'nominal' => 'integer',
        'saldo_sesudah' => 'integer',
        'payload' => 'array',
        'kedaluwarsa_pada' => 'datetime',
    ];

    public function pelanggan()
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }

    /** Bentuk yang dikirim ke aplikasi. */
    public function format(): array
    {
        $payload = (array) ($this->payload ?? []);

        return [
            'id' => $this->id,
            'referensi' => $this->referensi,
            'jenis' => $this->jenis,
            'arah' => $this->arah,
            'status' => $this->status,
            'nominal' => $this->nominal,
            'saldo_sesudah' => $this->saldo_sesudah,
            'metode' => $this->metode,
            'keterangan' => $this->keterangan,
            'qr_url' => $payload['qr_url'] ?? null,
            'qr_string' => $payload['qr_string'] ?? null,
            'va_number' => $payload['va_number'] ?? null,
            'bank' => $payload['bank'] ?? null,
            'kedaluwarsa_pada' => $this->kedaluwarsa_pada?->toIso8601String(),
            'dibuat_pada' => $this->created_at?->toIso8601String(),
        ];
    }
}
