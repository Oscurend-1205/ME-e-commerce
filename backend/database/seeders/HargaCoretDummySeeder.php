<?php

namespace Database\Seeders;

use App\Models\Produk;
use Illuminate\Database\Seeder;

/**
 * Data contoh untuk harga coret & label produk (hanya untuk demo/uji tampilan).
 * Aman dijalankan ulang: produk yang sudah punya harga coret / label tidak diubah.
 *
 *   php artisan db:seed --class=HargaCoretDummySeeder
 */
class HargaCoretDummySeeder extends Seeder
{
    /** Pengali harga asli terhadap harga jual (diambil bergilir menurut id produk). */
    private const PENGALI = [1.25, 1.4, 1.2, 1.5, 1.3];

    public function run(): void
    {
        $diubah = 0;

        foreach (Produk::orderBy('id')->get() as $produk) {
            $punyaCoret = $produk->harga_coret !== null;
            $punyaLabel = !empty($produk->label);
            $update = [];
            $pengali = null;

            // 2 dari 3 produk diberi diskon; sisanya tetap harga normal.
            if (!$punyaCoret && $produk->id % 3 !== 0 && $produk->harga > 0) {
                $pengali = self::PENGALI[$produk->id % count(self::PENGALI)];
                $update['harga_coret'] = (int) (ceil($produk->harga * $pengali / 1000) * 1000);
            } elseif ($punyaCoret && $produk->harga > 0) {
                $pengali = $produk->harga_coret / $produk->harga;
            }

            if (!$punyaLabel) {
                $label = [];
                if ($pengali !== null && $pengali >= 1.4) {
                    $label[] = 'flash_sale';
                }
                if ($produk->harga >= 250000) {
                    $label[] = 'eksklusif';
                }
                if ($produk->id % 4 === 0) {
                    $label[] = 'populer';
                }
                if ($label) {
                    $update['label'] = array_slice($label, 0, Produk::LABEL_MAKS);
                }
            }

            if ($update) {
                $produk->update($update);
                $diubah++;
            }
        }

        $this->command?->info("Harga coret & label contoh diisi pada {$diubah} produk.");
    }
}
