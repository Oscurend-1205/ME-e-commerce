<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KodePromo extends Model
{
    protected $table = 'kode_promo';

    protected $fillable = [
        'kode', 'deskripsi', 'jenis', 'nilai', 'maks_diskon', 'min_belanja',
        'kuota', 'terpakai', 'aktif', 'mulai_pada', 'berakhir_pada',
    ];

    protected $casts = [
        'nilai' => 'integer',
        'maks_diskon' => 'integer',
        'min_belanja' => 'integer',
        'kuota' => 'integer',
        'terpakai' => 'integer',
        'aktif' => 'boolean',
        'mulai_pada' => 'datetime',
        'berakhir_pada' => 'datetime',
    ];

    /** Kode selalu disimpan huruf besar tanpa spasi di tepi. */
    public function setKodeAttribute(string $nilai): void
    {
        $this->attributes['kode'] = strtoupper(trim($nilai));
    }

    public static function normalisasi(?string $kode): string
    {
        return strtoupper(trim((string) $kode));
    }

    /** Pesan alasan kode tidak dapat dipakai; null bila berlaku untuk [subtotal] produk. */
    public function alasanTidakBerlaku(int $subtotal): ?string
    {
        if (!$this->aktif) {
            return 'Kode promo sudah tidak aktif.';
        }
        if ($this->mulai_pada && now()->lt($this->mulai_pada)) {
            return 'Kode promo belum berlaku.';
        }
        if ($this->berakhir_pada && now()->gt($this->berakhir_pada)) {
            return 'Kode promo sudah kedaluwarsa.';
        }
        if ($this->kuota !== null && $this->terpakai >= $this->kuota) {
            return 'Kuota kode promo sudah habis.';
        }
        if ($subtotal < $this->min_belanja) {
            return 'Minimal belanja Rp ' . number_format($this->min_belanja, 0, ',', '.') . ' untuk memakai kode ini.';
        }

        return null;
    }

    /** Potongan harga produk (rupiah, tidak melebihi subtotal). */
    public function hitungDiskon(int $subtotal): int
    {
        $diskon = $this->jenis === 'persen'
            ? (int) floor($subtotal * min(100, $this->nilai) / 100)
            : $this->nilai;

        if ($this->maks_diskon !== null && $this->maks_diskon > 0) {
            $diskon = min($diskon, $this->maks_diskon);
        }

        return max(0, min($diskon, $subtotal));
    }
}
