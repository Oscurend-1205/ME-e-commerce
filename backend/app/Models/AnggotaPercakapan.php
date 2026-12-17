<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AnggotaPercakapan extends Model
{
    protected $table = 'anggota_percakapan';

    protected $fillable = ['percakapan_id', 'pelanggan_id', 'peran', 'terakhir_dibaca_id', 'terakhir_diterima_id'];

    protected $casts = ['terakhir_dibaca_id' => 'integer', 'terakhir_diterima_id' => 'integer'];

    public function percakapan(): BelongsTo
    {
        return $this->belongsTo(Percakapan::class, 'percakapan_id');
    }

    public function pelanggan(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }
}
