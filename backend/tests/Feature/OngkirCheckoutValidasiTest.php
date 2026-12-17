<?php

namespace Tests\Feature;

use App\Models\AlamatPelanggan;
use App\Models\Keranjang;
use App\Models\Kurir;
use App\Models\VarianProduk;
use App\Services\RajaOngkirService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Tests\TestCase;

/** Tarif ongkir kiriman aplikasi harus diverifikasi server, bukan dipercaya begitu saja. */
class OngkirCheckoutValidasiTest extends TestCase
{
    use RefreshDatabase;

    private const TARIF_ASLI = 42000;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        Cache::flush();

        $mock = $this->createPartialMock(RajaOngkirService::class, ['cekOngkir']);
        $mock->method('cekOngkir')->willReturn([
            'meta' => ['code' => 200],
            'data' => [[
                'name' => 'JNE', 'code' => 'jne', 'service' => 'REG',
                'description' => 'Reguler', 'cost' => self::TARIF_ASLI, 'etd' => '2-3 hari',
            ]],
        ]);
        $this->app->instance(RajaOngkirService::class, $mock);
    }

    private function siapkan(?string $kotaId = '17596'): array
    {
        $alamat = AlamatPelanggan::create([
            'pelanggan_id' => 1,
            'label' => 'Rumah',
            'nama_penerima' => 'Uji',
            'telepon' => '081234567890',
            'alamat' => 'Jl. Contoh 1',
            'kota_id' => $kotaId,
            'kota_nama' => 'Jakarta Pusat',
            'provinsi_nama' => 'DKI Jakarta',
            'utama' => true,
        ]);
        $item = Keranjang::create([
            'pelanggan_id' => 1,
            'produk_id' => 1,
            'varian_id' => VarianProduk::where('produk_id', 1)->firstOrFail()->id,
            'jumlah' => 1,
        ]);

        return [$alamat, $item, Kurir::firstOrFail()];
    }

    private function estimasi(array $payload)
    {
        return $this->postJson('/api/checkout/estimasi', $payload, ['X-Pelanggan-Id' => '1']);
    }

    public function test_tarif_sesuai_hitungan_server_diterima(): void
    {
        [$alamat, $item, $kurir] = $this->siapkan();

        $this->estimasi([
            'kurir_id' => $kurir->id,
            'item_keranjang_ids' => [$item->id],
            'alamat_id' => $alamat->id,
            'ongkir_rajaongkir' => self::TARIF_ASLI,
        ])->assertOk()->assertJsonPath('data.ongkir', self::TARIF_ASLI);
    }

    public function test_tarif_palsu_ditolak(): void
    {
        [$alamat, $item, $kurir] = $this->siapkan();

        $this->estimasi([
            'kurir_id' => $kurir->id,
            'item_keranjang_ids' => [$item->id],
            'alamat_id' => $alamat->id,
            'ongkir_rajaongkir' => 0,
        ])->assertStatus(422);
    }

    public function test_tarif_tanpa_alamat_bertujuan_ditolak(): void
    {
        [, $item, $kurir] = $this->siapkan(kotaId: null);

        $this->estimasi([
            'kurir_id' => $kurir->id,
            'item_keranjang_ids' => [$item->id],
            'ongkir_rajaongkir' => self::TARIF_ASLI,
        ])->assertStatus(422);
    }

    public function test_checkout_menolak_tarif_palsu_dan_tidak_membuat_pesanan(): void
    {
        [$alamat, $item, $kurir] = $this->siapkan();

        $this->postJson('/api/checkout', [
            'alamat_id' => $alamat->id,
            'kurir_id' => $kurir->id,
            'metode_pembayaran_id' => 1,
            'item_keranjang_ids' => [$item->id],
            'ongkir_rajaongkir' => 0,
        ], ['X-Pelanggan-Id' => '1', 'X-Kunci-Idempoten' => 'uji-ongkir-palsu'])
            ->assertStatus(422);

        $this->assertDatabaseMissing('pesanan', ['kunci_idempoten' => 'uji-ongkir-palsu']);
        $this->assertDatabaseHas('keranjang', ['id' => $item->id]);
    }
}
