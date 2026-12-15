<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PesanChat extends Model
{
    protected $table = 'pesan_chat';

    protected $fillable = ['percakapan_id', 'pengirim_id', 'jenis', 'isi'];

    public function pengirim(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pengirim_id');
    }

    public function format(int $pelangganId): array
    {
        return [
            'id' => $this->id,
            'percakapan_id' => $this->percakapan_id,
            'jenis' => $this->jenis,
            'isi' => $this->isi,
            'milik_saya' => $this->pengirim_id === $pelangganId,
            'pengirim' => $this->pengirim?->profilPublik(),
            'dibuat_pada' => $this->created_at?->toIso8601String(),
        ];
    }
}
