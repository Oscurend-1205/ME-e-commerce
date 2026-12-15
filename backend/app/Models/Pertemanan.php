<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Pertemanan extends Model
{
    protected $table = 'pertemanan';

    public const MENUNGGU = 'menunggu';
    public const DITERIMA = 'diterima';
    public const DITOLAK = 'ditolak';

    protected $fillable = ['pengirim_id', 'penerima_id', 'status', 'diterima_pada'];

    protected $casts = ['diterima_pada' => 'datetime'];

    public function pengirim(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pengirim_id');
    }

    public function penerima(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'penerima_id');
    }

    /** Relasi antara dua pelanggan, ke arah mana pun. */
    public static function antara(int $a, int $b): ?self
    {
        return static::where(function (Builder $q) use ($a, $b) {
            $q->where('pengirim_id', $a)->where('penerima_id', $b);
        })->orWhere(function (Builder $q) use ($a, $b) {
            $q->where('pengirim_id', $b)->where('penerima_id', $a);
        })->first();
    }

    public static function sudahBerteman(int $a, int $b): bool
    {
        return static::antara($a, $b)?->status === self::DITERIMA;
    }

    /** ID semua teman (status diterima) milik seorang pelanggan. */
    public static function idTeman(int $pelangganId): array
    {
        return static::where('status', self::DITERIMA)
            ->where(fn (Builder $q) => $q->where('pengirim_id', $pelangganId)->orWhere('penerima_id', $pelangganId))
            ->get(['pengirim_id', 'penerima_id'])
            ->map(fn (self $p) => $p->pengirim_id === $pelangganId ? $p->penerima_id : $p->pengirim_id)
            ->unique()
            ->values()
            ->all();
    }
}
