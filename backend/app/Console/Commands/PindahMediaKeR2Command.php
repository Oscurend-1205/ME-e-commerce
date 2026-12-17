<?php

namespace App\Console\Commands;

use App\Models\Pelanggan;
use App\Support\Media;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;

class PindahMediaKeR2Command extends Command
{
    protected $signature = 'media:pindah-ke-r2
        {--timpa : Unggah ulang walau berkas sudah ada di R2}
        {--ubah-db : Ubah kolom foto profil pelanggan dari /storage/... menjadi URL CDN}
        {--coba : Hanya tampilkan yang akan dikerjakan}';

    protected $description = 'Salin berkas media lokal (produk, chat, profil) ke Cloudflare R2';

    private const FOLDER = ['produk', 'chat', 'profil'];

    public function handle(): int
    {
        if (! Media::pakaiR2()) {
            $this->error('R2 belum aktif. Isi MEDIA_DISK=r2 dan semua R2_* di .env, lalu jalankan config:clear.');

            return self::FAILURE;
        }

        $r2 = Storage::disk('r2');
        $akar = storage_path('app/public');
        $naik = $lewat = $gagal = 0;

        foreach (self::FOLDER as $folder) {
            $dir = $akar.DIRECTORY_SEPARATOR.$folder;
            if (! File::isDirectory($dir)) {
                continue;
            }

            foreach (File::files($dir) as $berkas) {
                $kunci = $folder.'/'.$berkas->getFilename();

                if (! $this->option('timpa') && $r2->exists($kunci)) {
                    $lewat++;

                    continue;
                }

                if ($this->option('coba')) {
                    $this->line("akan diunggah: {$kunci}");
                    $naik++;

                    continue;
                }

                $aliran = fopen($berkas->getPathname(), 'r');
                $ok = $r2->put($kunci, $aliran, [
                    'ContentType' => mime_content_type($berkas->getPathname()) ?: 'application/octet-stream',
                ]);
                if (is_resource($aliran)) {
                    fclose($aliran);
                }

                if ($ok) {
                    $naik++;
                    $this->line("unggah: {$kunci}");
                } else {
                    $gagal++;
                    $this->warn("GAGAL: {$kunci}");
                }
            }
        }

        $this->info("Selesai. Diunggah: {$naik}, dilewati (sudah ada): {$lewat}, gagal: {$gagal}.");

        if ($this->option('ubah-db') && ! $this->option('coba') && $gagal === 0) {
            $diubah = 0;
            Pelanggan::where('foto', 'like', '/storage/profil/%')->each(function (Pelanggan $p) use (&$diubah) {
                $p->foto = Media::urlCdn('profil', basename($p->foto));
                $p->saveQuietly();
                $diubah++;
            });
            $this->info("Foto profil diubah ke URL CDN: {$diubah} pelanggan.");
        }

        return $gagal === 0 ? self::SUCCESS : self::FAILURE;
    }
}
