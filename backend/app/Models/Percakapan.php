<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Percakapan extends Model
{
    protected $table = 'percakapan';

    public const PRIBADI = 'pribadi';
    public const GRUP = 'grup';

    protected $fillable = ['tipe', 'nama', 'kunci_pribadi', 'dibuat_oleh', 'pesan_terakhir_pada', 'foto', 'latar'];

    protected $casts = ['pesan_terakhir_pada' => 'datetime'];

    public function anggota(): HasMany
    {
        return $this->hasMany(AnggotaPercakapan::class, 'percakapan_id');
    }

    public function pelanggan(): BelongsToMany
    {
        return $this->belongsToMany(Pelanggan::class, 'anggota_percakapan', 'percakapan_id', 'pelanggan_id')
            ->withPivot(['peran', 'terakhir_dibaca_id'])
            ->withTimestamps();
    }

    public function pesan(): HasMany
    {
        return $this->hasMany(PesanChat::class, 'percakapan_id');
    }

    private static function urlLampiran(?string $nama): ?string
    {
        return blank($nama) ? null : url('/api/chat/lampiran/' . basename($nama));
    }

    public function getFotoUrlAttribute(): ?string
    {
        return self::urlLampiran($this->foto);
    }

    public function getLatarUrlAttribute(): ?string
    {
        return self::urlLampiran($this->latar);
    }

    public static function kunciPribadi(int $a, int $b): string
    {
        return min($a, $b) . '-' . max($a, $b);
    }

    public function keanggotaan(int $pelangganId): ?AnggotaPercakapan
    {
        return $this->anggota()->where('pelanggan_id', $pelangganId)->first();
    }
}
