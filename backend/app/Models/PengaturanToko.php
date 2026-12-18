<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PengaturanToko extends Model
{
    /** Origin bawaan bila admin belum mengatur: Gambir, Jakarta Pusat (ID destinasi RajaOngkir Komerce V1). */
    public const KOTA_ID_DEFAULT = '17601';

    public const ALAMAT_DEFAULT = 'Jl. Medan Merdeka Barat No. 1, Gambir';

    protected $table = 'pengaturan_toko';

    protected $fillable = [
        'nama_toko',
        'telepon',
        'email',
        'alamat_lengkap',
        'kota_id',
        'nama_kota',
        'provinsi_id',
        'nama_provinsi',
        'kode_pos',
        'kurir_aktif',
        'biaya_penanganan',
    ];

    protected $casts = [
        'biaya_penanganan' => 'integer',
    ];

    /** Biaya penanganan bawaan (rupiah per pesanan) bila admin belum mengaturnya. */
    public const BIAYA_PENANGANAN_DEFAULT = 5000;

    public static function biayaPenanganan(): int
    {
        return max(0, (int) (static::getPengaturan()->biaya_penanganan ?? self::BIAYA_PENANGANAN_DEFAULT));
    }

    /**
     * Dapatkan satu-satunya baris data profil & konfigurasi toko.
     * Jika belum ada di database, buat otomatis dengan konfigurasi default.
     */
    public static function getPengaturan(): self
    {
        return static::firstOrCreate(
            ['id' => 1],
            [
                'nama_toko' => 'ME Atelier',
                'telepon' => '081234567890',
                'email' => 'contact@me-atelier.com',
                'alamat_lengkap' => self::ALAMAT_DEFAULT,
                'kota_id' => self::KOTA_ID_DEFAULT,
                'nama_kota' => 'JAKARTA PUSAT',
                'provinsi_id' => null,
                'nama_provinsi' => 'DKI JAKARTA',
                'kode_pos' => '10110',
                'kurir_aktif' => 'jne,sicepat,jnt,pos',
            ]
        );
    }

    /**
     * Ambil ID kota asal pengiriman default untuk RajaOngkir.
     */
    public static function getOriginKotaId(): string
    {
        return (string) (static::getPengaturan()->kota_id ?: self::KOTA_ID_DEFAULT);
    }
}

