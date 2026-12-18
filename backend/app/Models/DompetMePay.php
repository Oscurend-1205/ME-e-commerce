<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DompetMePay extends Model
{
    protected $table = 'dompet_me_pay';

    protected $fillable = ['pelanggan_id', 'saldo'];

    protected $casts = [
        'saldo' => 'integer',
    ];

    public function pelanggan()
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }
}
