<?php

namespace App\Models;

use App\Support\Media;
use Illuminate\Database\Eloquent\Model;

class Lookbook extends Model
{
    protected $table = 'lookbooks';

    protected $fillable = [
        'edisi',
        'judul',
        'subjudul',
        'kutipan',
        'cerita',
        'gambar_utama',
        'galeri',
        'urutan',
        'aktif',
    ];

    protected $casts = [
        'galeri' => 'array',
        'urutan' => 'integer',
        'aktif' => 'boolean',
    ];

    public static function resolveUrl(?string $file): ?string
    {
        if (blank($file)) {
            return null;
        }
        if (str_starts_with($file, 'http://') || str_starts_with($file, 'https://')) {
            return $file;
        }

        return Media::gambar($file);
    }

    public function formatApi(): array
    {
        $galeriUrls = collect($this->galeri ?? [])
            ->filter(fn (?string $f): bool => filled($f))
            ->map(fn (string $f): ?string => self::resolveUrl($f))
            ->filter()
            ->values()
            ->all();

        return [
            'id' => $this->id,
            'edisi' => $this->edisi,
            'judul' => $this->judul,
            'subjudul' => $this->subjudul ?? '',
            'kutipan' => $this->kutipan ?? '',
            'cerita' => $this->cerita ?? '',
            'gambar_utama_url' => self::resolveUrl($this->gambar_utama) ?? url('/api/gambar/hero-banner.jpg'),
            'galeri_urls' => $galeriUrls,
            'urutan' => (int) $this->urutan,
        ];
    }
}
