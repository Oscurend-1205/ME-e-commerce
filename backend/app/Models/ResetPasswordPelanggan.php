<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ResetPasswordPelanggan extends Model
{
    public const MASA_BERLAKU_MENIT = 15;

    public const MAKS_PERCOBAAN = 5;

    protected $table = 'reset_password_pelanggan';

    protected $fillable = [
        'pelanggan_id',
        'kode_hash',
        'kedaluwarsa',
        'percobaan',
    ];

    protected $hidden = [
        'kode_hash',
    ];

    protected function casts(): array
    {
        return [
            'kedaluwarsa' => 'datetime',
            'percobaan' => 'integer',
        ];
    }

    public function pelanggan()
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function masihBerlaku(): bool
    {
        return $this->kedaluwarsa->isFuture() && $this->percobaan < self::MAKS_PERCOBAAN;
    }
}
