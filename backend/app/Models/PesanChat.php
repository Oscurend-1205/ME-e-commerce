<?php

namespace App\Models;

use App\Support\Media;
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
        'balas_id',
        'tag',
        'dihapus_pada',
    ];

    protected $casts = [
        'ukuran_lampiran' => 'integer',
        'produk_id' => 'integer',
        'balas_id' => 'integer',
        'tag' => 'array',
        'dihapus_pada' => 'datetime',
    ];

    public function pengirim(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pengirim_id');
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class, 'produk_id');
    }

    public function balasan(): BelongsTo
    {
        return $this->belongsTo(PesanChat::class, 'balas_id');
    }

    public function dihapus(): bool
    {
        return $this->dihapus_pada !== null;
    }

    /** Teks yang aman ditampilkan (pratinjau daftar chat, kutipan balasan). */
    public function isiTampil(): string
    {
        return $this->dihapus() ? 'Pesan ini telah dihapus' : (string) $this->isi;
    }

    public function getLampiranUrlAttribute(): ?string
    {
        if (blank($this->lampiran)) {
            return null;
        }
        if (str_starts_with($this->lampiran, 'http://') || str_starts_with($this->lampiran, 'https://')) {
            return $this->lampiran;
        }

        return Media::lampiranChat($this->lampiran);
    }

    private function formatBalasan(int $pelangganId): ?array
    {
        $b = $this->balasan;
        if (!$b) {
            return null;
        }

        return [
            'id' => $b->id,
            'jenis' => $b->jenis,
            'isi' => mb_strimwidth($b->isiTampil(), 0, 100, '…'),
            'dihapus' => $b->dihapus(),
            'pengirim_nama' => $b->pengirim?->nama,
            'milik_saya' => $b->pengirim_id === $pelangganId,
        ];
    }

    public function format(int $pelangganId): array
    {
        $dihapus = $this->dihapus();
        $produkData = null;
        if (!$dihapus && $this->produk_id && $this->produk) {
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
            'isi' => $this->isiTampil(),
            'dihapus' => $dihapus,
            'lampiran_url' => $dihapus ? null : $this->lampiran_url,
            'nama_lampiran' => $dihapus ? null : $this->nama_lampiran,
            'ukuran_lampiran' => !$dihapus && $this->ukuran_lampiran ? (int) $this->ukuran_lampiran : null,
            'produk_id' => !$dihapus && $this->produk_id ? (int) $this->produk_id : null,
            'produk' => $produkData,
            'balas_id' => $this->balas_id ? (int) $this->balas_id : null,
            'balasan' => $this->formatBalasan($pelangganId),
            'tag' => $dihapus ? [] : array_values((array) $this->tag),
            'milik_saya' => $this->pengirim_id === $pelangganId,
            'pengirim' => $this->pengirim?->profilPublik(),
            'dibuat_pada' => $this->created_at?->toIso8601String(),
        ];
    }
}
