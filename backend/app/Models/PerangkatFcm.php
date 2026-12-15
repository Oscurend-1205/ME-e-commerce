<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PerangkatFcm extends Model
{
    protected $table = 'perangkat_fcm';

    protected $fillable = ['pelanggan_id', 'token', 'platform'];
}
