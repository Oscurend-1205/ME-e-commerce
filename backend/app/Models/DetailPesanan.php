<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class DetailPesanan extends Model
{
    use HasFactory;

    protected $table = 'detail_pesanan';

    protected $fillable = [
        'pesanan_id',
        'produk_id',
        'varian_id',
        'nama_produk',
        'ukuran',
        'warna',
        'harga_satuan',
        'jumlah',
        'subtotal',
    ];

    protected $casts = [
        'harga_satuan' => 'integer',
        'jumlah' => 'integer',
        'subtotal' => 'integer',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }

    /**
     * Baris detail milik pesanan yang belum berakhir (bukan 'selesai' / 'dibatalkan').
     */
    public function scopePadaPesananAktif($query)
    {
        return $query->whereHas('pesanan', fn ($q) => $q->whereNotIn('status', ['selesai', 'dibatalkan']));
    }

    public function produk()
    {
        return $this->belongsTo(Produk::class, 'produk_id');
    }

    public function varian()
    {
        return $this->belongsTo(VarianProduk::class, 'varian_id');
    }
}

