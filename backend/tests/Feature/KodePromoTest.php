<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\KodePromo;
use App\Models\Kurir;
use App\Models\VarianProduk;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KodePromoTest extends TestCase
{
    use RefreshDatabase;

    private function siapkan(): array
    {
        $this->seed(DatabaseSeeder::class);

        $item = Keranjang::create([
            'pelanggan_id' => 1,
            'produk_id' => 1,
            'varian_id' => VarianProduk::where('produk_id', 1)->firstOrFail()->id,
            'jumlah' => 2,
        ]);

        return [$item, Kurir::where('tarif', 20000)->firstOrFail()];
    }

    public function test_kode_contoh_asikinaja_memberi_diskon_40_persen_produk(): void
    {
        [$item, $kurir] = $this->siapkan();

        $this->assertDatabaseHas('kode_promo', ['kode' => 'ASIKINAJA', 'nilai' => 40]);

        $cek = $this->postJson('/api/checkout/promo', [
            'kode_promo' => ' asikinaja ',
            'item_keranjang_ids' => [$item->id],
        ], ['X-Pelanggan-Id' => '1'])->assertOk();

        $subtotal = $cek->json('data.subtotal');
        $this->assertSame((int) floor($subtotal * 40 / 100), $cek->json('data.diskon'));

        $est = $this->postJson('/api/checkout/estimasi', [
            'kurir_id' => $kurir->id,
            'item_keranjang_ids' => [$item->id],
            'kode_promo' => 'ASIKINAJA',
        ], ['X-Pelanggan-Id' => '1'])->assertOk();

        $this->assertSame($cek->json('data.diskon'), $est->json('data.diskon'));
        $this->assertSame(
            $est->json('data.subtotal') - $est->json('data.diskon') + $est->json('data.ongkir') + $est->json('data.biaya_penanganan'),
            $est->json('data.total')
        );
    }

    public function test_kode_tidak_dikenal_dan_nonaktif_ditolak(): void
    {
        [$item] = $this->siapkan();

        $this->postJson('/api/checkout/promo', [
            'kode_promo' => 'TIDAKADA',
            'item_keranjang_ids' => [$item->id],
        ], ['X-Pelanggan-Id' => '1'])->assertStatus(422);

        KodePromo::where('kode', 'ASIKINAJA')->update(['aktif' => false]);

        $this->postJson('/api/checkout/promo', [
            'kode_promo' => 'ASIKINAJA',
            'item_keranjang_ids' => [$item->id],
        ], ['X-Pelanggan-Id' => '1'])->assertStatus(422);
    }

    public function test_diskon_nominal_dibatasi_subtotal_dan_maks_diskon(): void
    {
        $promo = new KodePromo(['kode' => 'x', 'jenis' => 'persen', 'nilai' => 50, 'maks_diskon' => 10000]);
        $this->assertSame(10000, $promo->hitungDiskon(100000));

        $nominal = new KodePromo(['kode' => 'y', 'jenis' => 'nominal', 'nilai' => 500000]);
        $this->assertSame(80000, $nominal->hitungDiskon(80000));
    }
}
