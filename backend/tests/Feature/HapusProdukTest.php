<?php

namespace Tests\Feature;

use App\Filament\Resources\Produks\Pages\ListProduks;
use App\Filament\Resources\VarianProduks\Pages\ListVarianProduks;
use App\Models\DetailPesanan;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Models\VarianProduk;
use Database\Seeders\DatabaseSeeder;
use Filament\Actions\Testing\TestAction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class HapusProdukTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        config(['keamanan.mode_uts' => true]); // CRUD produk tanpa X-Admin-Key
    }

    private function produkDenganPesanan(): array
    {
        $detail = DetailPesanan::whereNotNull('produk_id')->firstOrFail();

        return [$detail, $detail->pesanan, $detail->produk_id];
    }

    public function test_produk_di_pesanan_selesai_bisa_dihapus_dan_riwayat_tetap_utuh(): void
    {
        [$detail, $pesanan, $produkId] = $this->produkDenganPesanan();
        // Semua pesanan yang memuat produk ini dianggap selesai
        Pesanan::whereHas('detail', fn ($q) => $q->where('produk_id', $produkId))->update(['status' => 'selesai']);
        $namaSnapshot = $detail->nama_produk;

        $this->deleteJson("/api/produk/{$produkId}")->assertOk();

        $this->assertNull(Produk::find($produkId));
        $detail->refresh();
        $this->assertNull($detail->produk_id);
        $this->assertNull($detail->varian_id);
        $this->assertSame($namaSnapshot, $detail->nama_produk);

        // Rincian pesanan tetap bisa dibuka pemiliknya
        $token = $pesanan->pelanggan->buatTokenBaru();
        $this->withToken($token)->getJson("/api/pesanan/{$pesanan->id}")
            ->assertOk()
            ->assertJsonPath('data.detail.0.nama_produk', $namaSnapshot);
    }

    public function test_produk_di_pesanan_aktif_ditolak_409(): void
    {
        [, $pesanan, $produkId] = $this->produkDenganPesanan();
        $pesanan->update(['status' => 'diproses']);

        $this->deleteJson("/api/produk/{$produkId}")->assertConflict();
        $this->assertNotNull(Produk::find($produkId));
    }

    public function test_update_api_yang_membuang_varian_di_pesanan_aktif_ditolak_409_tanpa_perubahan(): void
    {
        $detail = DetailPesanan::whereNotNull('varian_id')->firstOrFail();
        $detail->pesanan->update(['status' => 'diproses']);
        $produk = Produk::with('varian')->findOrFail($detail->produk_id);
        $varianLain = $produk->varian->where('id', '!=', $detail->varian_id)->values();
        $this->assertNotEmpty($varianLain, 'Seeder diharapkan punya >1 varian per produk');

        // Kirim daftar varian TANPA varian yang sedang dipesan, plus ubah nama produk
        $this->putJson("/api/produk/{$produk->id}", [
            'nama' => 'Nama Seharusnya Tidak Tersimpan',
            'varian' => $varianLain->map(fn ($v) => [
                'id' => $v->id, 'ukuran' => $v->ukuran, 'warna' => $v->warna, 'stok' => $v->stok,
            ])->all(),
        ])->assertConflict()->assertJsonPath('code', '409');

        // Transaksi dibatalkan seluruhnya
        $this->assertNotNull(VarianProduk::find($detail->varian_id));
        $this->assertNotSame('Nama Seharusnya Tidak Tersimpan', $produk->fresh()->nama);
    }

    public function test_tombol_hapus_filament_menolak_produk_di_pesanan_aktif(): void
    {
        [, $pesanan, $produkId] = $this->produkDenganPesanan();
        $pesanan->update(['status' => 'dikirim']);
        $this->actingAs(User::factory()->create());

        Livewire::test(ListProduks::class)
            ->callAction(TestAction::make('delete')->table(Produk::findOrFail($produkId)))
            ->assertNotified('Tidak dapat dihapus');

        $this->assertNotNull(Produk::find($produkId));
    }

    public function test_tombol_hapus_filament_menghapus_produk_di_pesanan_selesai(): void
    {
        [, , $produkId] = $this->produkDenganPesanan();
        Pesanan::whereHas('detail', fn ($q) => $q->where('produk_id', $produkId))->update(['status' => 'selesai']);
        $this->actingAs(User::factory()->create());

        Livewire::test(ListProduks::class)
            ->callAction(TestAction::make('delete')->table(Produk::findOrFail($produkId)));

        $this->assertNull(Produk::find($produkId));
    }

    public function test_hapus_massal_filament_varian_dibatalkan_bila_ada_yang_terpakai(): void
    {
        $detail = DetailPesanan::whereNotNull('varian_id')->firstOrFail();
        $detail->pesanan->update(['status' => 'diproses']);
        $varianBebas = VarianProduk::whereNotIn('id', DetailPesanan::whereNotNull('varian_id')->select('varian_id'))->firstOrFail();
        $this->actingAs(User::factory()->create());

        Livewire::test(ListVarianProduks::class)
            ->selectTableRecords([$detail->varian_id, $varianBebas->id])
            ->callAction(TestAction::make('delete')->table()->bulk())
            ->assertNotified('Tidak dapat dihapus');

        // Tidak ada yang terhapus, termasuk varian yang bebas
        $this->assertNotNull(VarianProduk::find($detail->varian_id));
        $this->assertNotNull(VarianProduk::find($varianBebas->id));
    }

    public function test_produk_tanpa_pesanan_bisa_dihapus(): void
    {
        $produk = Produk::whereDoesntHave('varian', fn ($q) => $q->whereIn('id', DetailPesanan::select('varian_id')))
            ->whereNotIn('id', DetailPesanan::whereNotNull('produk_id')->select('produk_id'))
            ->firstOrFail();

        $this->deleteJson("/api/produk/{$produk->id}")->assertOk();
        $this->assertNull(Produk::find($produk->id));
    }
}
