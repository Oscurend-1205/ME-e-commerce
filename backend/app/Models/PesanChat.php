<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PesanChat extends Model
{
    protected $table = 'pesan_chat';

    protected $fillable = [
        'percakapan_id',
        'pengirim_id',
        'jenis',
        'isi',
        'lampiran',
        'nama_lampiran',
        'ukuran_lampiran',
        'produk_id',
    ];

    protected $casts = [
        'ukuran_lampiran' => 'integer',
        'produk_id' => 'integer',
    ];

    public function pengirim(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pengirim_id');
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class, 'produk_id');
    }

    public function getLampiranUrlAttribute(): ?string
    {
        if (blank($this->lampiran)) {
            return null;
        }
        if (str_starts_with($this->lampiran, 'http://') || str_starts_with($this->lampiran, 'https://')) {
            return $this->lampiran;
        }

        return url('/api/chat/lampiran/' . basename($this->lampiran));
    }

    public function format(int $pelangganId): array
    {
        $produkData = null;
        if ($this->produk_id && $this->produk) {
            $produkData = [
                'id' => $this->produk->id,
                'nama' => $this->produk->nama,
                'harga' => (int) $this->produk->harga,
                'kategori' => $this->produk->kategori?->nama ?? '',
                'merek' => $this->produk->merek ?? 'ME',
                'gambar_url' => $this->produk->gambar_url,
            ];
        }

        return [
            'id' => $this->id,
            'percakapan_id' => $this->percakapan_id,
            'jenis' => $this->jenis,
            'isi' => $this->isi,
            'lampiran_url' => $this->lampiran_url,
            'nama_lampiran' => $this->nama_lampiran,
            'ukuran_lampiran' => $this->ukuran_lampiran ? (int) $this->ukuran_lampiran : null,
            'produk_id' => $this->produk_id ? (int) $this->produk_id : null,
            'produk' => $produkData,
            'milik_saya' => $this->pengirim_id === $pelangganId,
            'pengirim' => $this->pengirim?->profilPublik(),
            'dibuat_pada' => $this->created_at?->toIso8601String(),
        ];
    }
}
