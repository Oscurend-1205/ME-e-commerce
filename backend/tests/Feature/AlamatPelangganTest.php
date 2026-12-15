<?php

namespace Tests\Feature;

use App\Models\AlamatPelanggan;
use App\Models\Keranjang;
use App\Models\Kurir;
use App\Models\MetodePembayaran;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\VarianProduk;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AlamatPelangganTest extends TestCase
{
    use RefreshDatabase;

    private function header(int $pelangganId = 1): array
    {
        return ['X-Pelanggan-Id' => (string) $pelangganId];
    }

    private function dataAlamat(array $ubah = []): array
    {
        return array_merge([
            'label' => 'Rumah',
            'nama_penerima' => 'Budi Santoso',
            'telepon' => '+62 81234567890',
            'alamat' => 'Jl. Kebon Sirih No. 5, GAMBIR, JAKARTA PUSAT',
            'kota_id' => '17601',
            'kota_nama' => 'JAKARTA PUSAT',
            'provinsi_nama' => 'DKI JAKARTA',
            'kode_pos' => '10110',
        ], $ubah);
    }

    public function test_alamat_pertama_otomatis_utama_dan_hanya_satu_utama(): void
    {
        $this->seed(DatabaseSeeder::class);

        $pertama = $this->postJson('/api/alamat', $this->dataAlamat(), $this->header())
            ->assertCreated()
            ->assertJsonPath('data.utama', true)
            ->json('data.id');

        $kedua = $this->postJson('/api/alamat', $this->dataAlamat(['label' => 'Kantor', 'utama' => true]), $this->header())
            ->assertCreated()
            ->assertJsonPath('data.utama', true)
            ->json('data.id');

        $this->assertFalse(AlamatPelanggan::find($pertama)->utama);
        $this->assertSame(1, AlamatPelanggan::where('pelanggan_id', 1)->where('utama', true)->count());

        $this->patchJson("/api/alamat/{$pertama}/utama", [], $this->header())
            ->assertOk()
            ->assertJsonPath('data.0.id', $pertama);
        $this->assertFalse(AlamatPelanggan::find($kedua)->utama);
    }

    public function test_hapus_alamat_utama_memindahkan_status_utama(): void
    {
        $this->seed(DatabaseSeeder::class);

        $pertama = $this->postJson('/api/alamat', $this->dataAlamat(), $this->header())->json('data.id');
        $kedua = $this->postJson('/api/alamat', $this->dataAlamat(['label' => 'Kantor']), $this->header())->json('data.id');

        $this->deleteJson("/api/alamat/{$pertama}", [], $this->header())
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->assertTrue(AlamatPelanggan::find($kedua)->utama);
    }

    public function test_alamat_pelanggan_lain_tidak_dapat_diakses(): void
    {
        $this->seed(DatabaseSeeder::class);
        $lain = Pelanggan::create(['nama' => 'Lain', 'email' => 'lain@example.test']);

        $id = $this->postJson('/api/alamat', $this->dataAlamat(), $this->header())->json('data.id');

        $this->getJson('/api/alamat', $this->header($lain->id))->assertOk()->assertJsonCount(0, 'data');
        $this->putJson("/api/alamat/{$id}", ['alamat' => 'Diretas'], $this->header($lain->id))->assertNotFound();
        $this->deleteJson("/api/alamat/{$id}", [], $this->header($lain->id))->assertNotFound();
    }

    public function test_alamat_wajib_login(): void
    {
        $this->getJson('/api/alamat')->assertUnauthorized();
    }

    private function siapkanKeranjang(): Keranjang
    {
        $produk = Produk::findOrFail(1);

        return Keranjang::create([
            'pelanggan_id' => 1,
            'produk_id' => $produk->id,
            'varian_id' => VarianProduk::where('produk_id', $produk->id)->firstOrFail()->id,
            'jumlah' => 1,
        ]);
    }

    public function test_checkout_memakai_data_dari_buku_alamat(): void
    {
        $this->seed(DatabaseSeeder::class);
        $alamatId = $this->postJson('/api/alamat', $this->dataAlamat(), $this->header())->json('data.id');
        $item = $this->siapkanKeranjang();

        $response = $this->postJson('/api/checkout', [
            'alamat_id' => $alamatId,
            // Data klien diabaikan bila alamat_id dikirim
            'nama' => 'Nama Palsu',
            'alamat' => 'Alamat Palsu',
            'kurir_id' => Kurir::firstOrFail()->id,
            'metode_pembayaran_id' => MetodePembayaran::where('kode', 'tunai_di_tempat')->firstOrFail()->id,
            'item_keranjang_ids' => [$item->id],
        ], $this->header() + ['X-Kunci-Idempoten' => 'checkout-alamat-buku'])
            ->assertCreated()
            ->assertJsonPath('data.nama_penerima', 'Budi Santoso')
            ->assertJsonPath('data.telepon_penerima', '+62 81234567890')
            ->assertJsonPath('data.alamat_pelanggan_id', $alamatId);

        $pesanan = Pesanan::findOrFail($response->json('data.id'));
        $this->assertStringContainsString('Kebon Sirih', $pesanan->alamat);
        $this->assertStringContainsString('10110', $pesanan->alamat);

        // Snapshot tetap utuh setelah alamat di buku alamat dihapus
        $this->deleteJson("/api/alamat/{$alamatId}", [], $this->header())->assertOk();
        $this->assertSame('Budi Santoso', $pesanan->fresh()->nama_penerima);
        $this->assertNull($pesanan->fresh()->alamat_pelanggan_id);
    }

    public function test_checkout_menolak_alamat_milik_pelanggan_lain(): void
    {
        $this->seed(DatabaseSeeder::class);
        $lain = Pelanggan::create(['nama' => 'Lain', 'email' => 'lain2@example.test']);
        $alamatLain = AlamatPelanggan::create(array_merge($this->dataAlamat(), ['pelanggan_id' => $lain->id]));
        $item = $this->siapkanKeranjang();

        $this->postJson('/api/checkout', [
            'alamat_id' => $alamatLain->id,
            'kurir_id' => Kurir::firstOrFail()->id,
            'metode_pembayaran_id' => MetodePembayaran::where('kode', 'tunai_di_tempat')->firstOrFail()->id,
            'item_keranjang_ids' => [$item->id],
        ], $this->header() + ['X-Kunci-Idempoten' => 'checkout-alamat-lain'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['alamat_id'], 'errors');

        $this->assertDatabaseHas('keranjang', ['id' => $item->id]);
    }

    public function test_checkout_manual_mengisi_nama_dan_telepon_dari_profil(): void
    {
        $this->seed(DatabaseSeeder::class);
        $pelanggan = Pelanggan::findOrFail(1);
        $pelanggan->update(['no_telp' => '081111222333']);
        $item = $this->siapkanKeranjang();

        $this->postJson('/api/checkout', [
            'nama' => '',
            'alamat' => 'Jl. Manual No. 1, Bandung',
            'kurir_id' => Kurir::firstOrFail()->id,
            'metode_pembayaran_id' => MetodePembayaran::where('kode', 'tunai_di_tempat')->firstOrFail()->id,
            'item_keranjang_ids' => [$item->id],
        ], $this->header() + ['X-Kunci-Idempoten' => 'checkout-manual-profil'])
            ->assertStatus(422);

        $this->postJson('/api/checkout', [
            'nama' => $pelanggan->nama,
            'alamat' => 'Jl. Manual No. 1, Bandung',
            'kurir_id' => Kurir::firstOrFail()->id,
            'metode_pembayaran_id' => MetodePembayaran::where('kode', 'tunai_di_tempat')->firstOrFail()->id,
            'item_keranjang_ids' => [$item->id],
        ], $this->header() + ['X-Kunci-Idempoten' => 'checkout-manual-profil-2'])
            ->assertCreated()
            ->assertJsonPath('data.telepon_penerima', '081111222333');
    }
}
