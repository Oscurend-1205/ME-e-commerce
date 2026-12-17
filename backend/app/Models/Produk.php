<?php

namespace App\Models;

use App\Support\Media;
use App\Exceptions\ProdukTerpakaiException;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Produk extends Model
{
    use HasFactory;

    /** Label/tag yang boleh dipilih admin (maks. 2 per produk). */
    public const LABEL_TERSEDIA = [
        'eksklusif' => 'Eksklusif',
        'populer' => 'Populer',
        'flash_sale' => 'Flash Sale',
    ];

    public const LABEL_MAKS = 2;

    protected $table = 'produk';

    protected $fillable = [
        'kategori_id',
        'nama',
        'harga',
        'harga_coret',
        'label',
        'tersedia',
        'deskripsi',
        'bahan',
        'merek',
        'gambar',
    ];

    protected $casts = [
        'harga' => 'integer',
        'harga_coret' => 'integer',
        'label' => 'array',
        'tersedia' => 'boolean',
    ];

    protected static function booted(): void
    {
        // Varian ikut terhapus lewat cascade basis data (tanpa event model), jadi
        // pemeriksaan produk mencakup rujukan produk_id maupun varian miliknya.
        static::deleting(function (Produk $produk): void {
            if ($produk->terpakaiPesananAktif()) {
                throw new ProdukTerpakaiException(
                    'Produk tidak dapat dihapus karena masih terhubung dengan pesanan yang sedang aktif. Nonaktifkan produk (tersedia = false) bila tidak ingin dijual lagi.'
                );
            }
        });
    }

    /** Label valid saja, tanpa duplikat, maksimal LABEL_MAKS. */
    public function labelBersih(): array
    {
        $label = array_values(array_unique(array_filter(
            (array) $this->label,
            fn ($l) => is_string($l) && array_key_exists($l, self::LABEL_TERSEDIA)
        )));

        return array_slice($label, 0, self::LABEL_MAKS);
    }

    /** Harga coret hanya berlaku bila lebih besar dari harga jual. */
    public function hargaCoretEfektif(): ?int
    {
        return $this->harga_coret !== null && $this->harga_coret > $this->harga
            ? (int) $this->harga_coret
            : null;
    }

    public function terpakaiPesananAktif(): bool
    {
        return DetailPesanan::padaPesananAktif()
            ->where(function ($q) {
                $q->where('produk_id', $this->id)
                    ->orWhereIn('varian_id', VarianProduk::where('produk_id', $this->id)->select('id'));
            })
            ->exists();
    }

    public function kategori()
    {
        return $this->belongsTo(Kategori::class, 'kategori_id');
    }

    public function varian()
    {
        return $this->hasMany(VarianProduk::class, 'produk_id');
    }

    public function fotos()
    {
        return $this->hasMany(FotoProduk::class, 'produk_id')->orderBy('urutan', 'asc');
    }

    public function getStokAttribute()
    {
        return (int) $this->varian()->sum('stok');
    }

    public function getGambarUrlAttribute(): ?string
    {
        if (blank($this->gambar)) {
            return url('/api/gambar/1.jpg');
        }
        if (str_starts_with($this->gambar, 'http://') || str_starts_with($this->gambar, 'https://')) {
            return $this->gambar;
        }
        return Media::gambar($this->gambar);
    }

    /**
     * Format data sesuai kontrak 7 kunci inti + 2 kolom domain
     */
    public function formatRingkas(): array
    {
        $daftarFoto = [];
        $koleksiFoto = $this->relationLoaded('fotos') ? $this->fotos : $this->fotos()->get();
        if ($koleksiFoto->isNotEmpty()) {
            $daftarFoto = $koleksiFoto->map(function ($f) {
                return [
                    'id' => $f->id,
                    'url' => $f->url,
                    'urutan' => (int) $f->urutan,
                ];
            })->values()->all();
        } elseif ($this->gambar_url) {
            $daftarFoto = [
                [
                    'id' => 0,
                    'url' => $this->gambar_url,
                    'urutan' => 1,
                ],
            ];
        }

        return [
            'id' => $this->id,
            'nama' => $this->nama,
            'harga' => (int) $this->harga,
            'harga_coret' => $this->hargaCoretEfektif(),
            'label' => $this->labelBersih(),
            'kategori' => $this->kategori ? $this->kategori->nama : '',
            'stok' => (int) ($this->varian ? $this->varian->sum('stok') : 0),
            'tersedia' => (bool) $this->tersedia,
            'deskripsi' => $this->deskripsi,
            'bahan' => $this->bahan,
            'merek' => $this->merek,
            'gambar' => $this->gambar,
            'gambar_url' => $this->gambar_url,
            'fotos' => $daftarFoto,
            'varian' => $this->varian ? $this->varian->map(function ($v) {
                return [
                    'id' => $v->id,
                    'ukuran' => $v->ukuran,
                    'warna' => $v->warna,
                    'stok' => (int) $v->stok,
                ];
            })->values()->all() : [],
        ];
    }

    /**
     * Format rincian produk lengkap dengan array varian
     */
    public function formatRincian(): array
    {
        $data = $this->formatRingkas();
        $data['varian'] = $this->varian->map(function ($v) {
            return [
                'id' => $v->id,
                'ukuran' => $v->ukuran,
                'warna' => $v->warna,
                'stok' => (int) $v->stok,
            ];
        })->values()->all();

        return $data;
    }
}

