<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AlamatPelanggan extends Model
{
    protected $table = 'alamat_pelanggan';

    protected $fillable = [
        'pelanggan_id',
        'label',
        'nama_penerima',
        'telepon',
        'alamat',
        'catatan',
        'kota_id',
        'kota_nama',
        'desa',
        'kecamatan',
        'provinsi_nama',
        'kode_pos',
        'latitude',
        'longitude',
        'utama',
    ];

    protected $casts = [
        'utama' => 'boolean',
        'latitude' => 'float',
        'longitude' => 'float',
    ];

    public function pelanggan(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function format(): array
    {
        return [
            'id' => $this->id,
            'label' => $this->label,
            'nama_penerima' => $this->nama_penerima,
            'telepon' => $this->telepon,
            'alamat' => $this->alamat,
            'catatan' => $this->catatan ?? '',
            'kota_id' => $this->kota_id,
            'kota_nama' => $this->kota_nama,
            'desa' => $this->desa ?? '',
            'kecamatan' => $this->kecamatan ?? '',
            'provinsi_nama' => $this->provinsi_nama,
            'kode_pos' => $this->kode_pos,
            'latitude' => $this->latitude,
            'longitude' => $this->longitude,
            'utama' => (bool) $this->utama,
        ];
    }
}
