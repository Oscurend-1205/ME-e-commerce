<?php

namespace App\Support;

/**
 * Satu pintu untuk penyimpanan media unggahan.
 *
 * - MEDIA_DISK=r2 + kredensial R2 lengkap  → berkas disimpan di Cloudflare R2
 *   dan URL publiknya langsung ke domain CDN (tanpa melewati PHP).
 * - Selain itu → disk lokal `public`, dilayani rute /api/gambar & /api/chat/lampiran.
 */
class Media
{
    /** R2 hanya dipakai bila dipilih DAN konfigurasinya lengkap. */
    public static function pakaiR2(): bool
    {
        if (config('filesystems.media_disk') !== 'r2') {
            return false;
        }

        $r2 = (array) config('filesystems.disks.r2');

        foreach (['key', 'secret', 'bucket', 'endpoint', 'url'] as $kunci) {
            if (blank($r2[$kunci] ?? null)) {
                return false;
            }
        }

        return true;
    }

    /** Nama disk untuk menyimpan, membaca, dan menghapus media. */
    public static function disk(): string
    {
        return self::pakaiR2() ? 'r2' : 'public';
    }

    /** URL publik CDN untuk berkas di folder tertentu pada bucket R2. */
    public static function urlCdn(string $folder, string $berkas): string
    {
        return rtrim((string) config('filesystems.disks.r2.url'), '/')
            .'/'.trim($folder, '/').'/'.rawurlencode(basename($berkas));
    }

    /** URL gambar produk, banner, lookbook, dan aset tampilan (folder `produk`). */
    public static function gambar(string $berkas): string
    {
        return self::pakaiR2()
            ? self::urlCdn('produk', $berkas)
            : url('/api/gambar/'.basename($berkas));
    }

    /** URL lampiran chat (folder `chat`). */
    public static function lampiranChat(string $berkas): string
    {
        return self::pakaiR2()
            ? self::urlCdn('chat', $berkas)
            : url('/api/chat/lampiran/'.basename($berkas));
    }

    /** Nilai kolom `foto` pelanggan setelah mengunggah ke folder `profil`. */
    public static function fotoProfil(string $pathTersimpan): string
    {
        return self::pakaiR2()
            ? self::urlCdn('profil', $pathTersimpan)
            : '/storage/'.ltrim($pathTersimpan, '/');
    }
}
