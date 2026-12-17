<?php

namespace Tests\Feature;

use App\Filament\Resources\Produks\Pages\EditProduk;
use App\Models\Kategori;
use App\Models\Produk;
use App\Models\User;
use App\Models\VarianProduk;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class LabelHargaCoretProdukTest extends TestCase
{
    use RefreshDatabase;

    private function buatProduk(array $atribut = []): Produk
    {
        $kategori = Kategori::create(['nama' => 'Pakaian']);
        $produk = Produk::create($atribut + [
            'kategori_id' => $kategori->id,
            'nama' => 'Kaos Polos',
            'harga' => 100000,
            'tersedia' => true,
            'bahan' => 'Katun',
            'merek' => 'ME',
        ]);
        VarianProduk::create(['produk_id' => $produk->id, 'ukuran' => 'M', 'warna' => 'Hitam', 'stok' => 5]);

        return $produk->fresh(['kategori', 'varian']);
    }

    public function test_format_menyertakan_label_dan_harga_coret_valid(): void
    {
        $produk = $this->buatProduk(['harga_coret' => 150000, 'label' => ['populer', 'flash_sale']]);

        $data = $produk->formatRingkas();
        $this->assertSame(150000, $data['harga_coret']);
        $this->assertSame(['populer', 'flash_sale'], $data['label']);
    }

    public function test_harga_coret_tidak_lebih_besar_diabaikan_dan_label_dibatasi(): void
    {
        $produk = $this->buatProduk([
            'harga_coret' => 90000,
            'label' => ['eksklusif', 'populer', 'flash_sale', 'ngawur'],
        ]);

        $data = $produk->formatRingkas();
        $this->assertNull($data['harga_coret']);
        $this->assertSame(['eksklusif', 'populer'], $data['label']);
    }

    public function test_form_admin_menolak_lebih_dari_dua_label(): void
    {
        $produk = $this->buatProduk();
        $this->actingAs(User::factory()->create());

        Livewire::test(EditProduk::class, ['record' => $produk->getKey()])
            ->fillForm(['label' => ['eksklusif', 'populer', 'flash_sale']])
            ->call('save')
            ->assertHasFormErrors(['label']);
    }

    public function test_form_admin_menolak_harga_coret_lebih_kecil_dari_harga(): void
    {
        $produk = $this->buatProduk();
        $this->actingAs(User::factory()->create());

        Livewire::test(EditProduk::class, ['record' => $produk->getKey()])
            ->fillForm(['harga_coret' => 50000])
            ->call('save')
            ->assertHasFormErrors(['harga_coret']);
    }

    public function test_form_admin_menyimpan_label_dan_harga_coret(): void
    {
        $produk = $this->buatProduk();
        $this->actingAs(User::factory()->create());

        Livewire::test(EditProduk::class, ['record' => $produk->getKey()])
            ->fillForm(['harga_coret' => 150000, 'label' => ['eksklusif', 'populer']])
            ->call('save')
            ->assertHasNoFormErrors();

        $produk->refresh();
        $this->assertSame(150000, $produk->harga_coret);
        $this->assertSame(['eksklusif', 'populer'], $produk->label);
    }
}
