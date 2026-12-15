<?php

namespace Tests\Feature;

use App\Models\Kategori;
use App\Models\Kurir;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PortalTokoDanKurirTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_tamu_diarahkan_ke_login(): void
    {
        $this->get('/portal')->assertRedirect('/login');
        $this->get('/toko')->assertRedirect('/login');
        $this->get('/kurir')->assertRedirect('/login');

        $this->get('/login')
            ->assertOk()
            ->assertSee('Masuk ke Toko ME')
            ->assertDontSee('Admin');
    }

    public function test_redirect_setelah_login_berdasarkan_akun(): void
    {
        $petugas = User::factory()->create([
            'email' => 'kurir@toko-me.test',
            'password' => 'rahasia123',
        ]);

        $this->post('/login', [
            'email' => 'kurir@toko-me.test',
            'password' => 'rahasia123',
        ])->assertRedirect('/portal');

        $this->get('/portal')->assertOk()->assertDontSee('Buka Admin');

        $this->post('/logout')->assertRedirect('/login');

        $this->post('/login', [
            'email' => 'admin@toko-me.test',
            'password' => 'password',
        ])->assertRedirect('/admin');
    }

    public function test_halaman_portal_toko_dan_kurir_dapat_dibuka(): void
    {
        $this->actingAs(User::factory()->create());

        $this->get('/portal')
            ->assertOk()
            ->assertSee('Portal Toko ME')
            ->assertSee('Portal Kurir');

        $this->get('/toko')
            ->assertOk()
            ->assertSee('Operasional Toko ME');

        $this->get('/kurir')
            ->assertOk()
            ->assertSee('Portal Kurir Lapangan');
    }

    public function test_alur_toko_kemas_kirim_dan_kurir_selesai(): void
    {
        $this->actingAs(User::factory()->create());

        $pesanan = Pesanan::firstOrFail();
        $pesanan->forceFill(['status' => 'dibayar'])->saveQuietly();
        $kurir = Kurir::firstOrFail();

        // 1. Toko konfirmasi & kemas
        $this->post(route('portal.toko.status', $pesanan), [
            'status' => 'diproses',
        ])->assertRedirect();

        $this->assertSame('diproses', $pesanan->fresh()->status);

        // 2. Toko kirim ke kurir wajib nomor resi
        $this->post(route('portal.toko.status', $pesanan), [
            'status' => 'dikirim',
            'kurir_id' => $kurir->id,
            'nomor_resi' => '',
        ])->assertSessionHasErrors('nomor_resi');

        // 3. Toko kirim dengan resi valid
        $this->post(route('portal.toko.status', $pesanan), [
            'status' => 'dikirim',
            'kurir_id' => $kurir->id,
            'nomor_resi' => 'RESI-ME-001',
        ])->assertRedirect();

        $pesanan->refresh();
        $this->assertSame('dikirim', $pesanan->status);
        $this->assertSame('RESI-ME-001', $pesanan->nomor_resi);
        $this->assertNotEmpty($pesanan->rute_pemberhentian);
        $this->assertSame(0, $pesanan->indeks_pemberhentian);

        // 3b. Kurir lanjutkan perjalanan ke pemberhentian berikutnya
        $this->post(route('portal.kurir.lanjutkan', $pesanan))
            ->assertRedirect();
        $this->assertSame(1, $pesanan->fresh()->indeks_pemberhentian);

        // 4. Kurir tandai sudah diterima
        $this->post(route('portal.kurir.selesai', $pesanan))
            ->assertRedirect();

        $pesanan->refresh();
        $this->assertSame('selesai', $pesanan->status);
        $this->assertNotNull($pesanan->selesai_pada);
    }

    public function test_toko_dapat_input_baju_dan_atur_stok(): void
    {
        $this->actingAs(User::factory()->create());
        $kategori = Kategori::firstOrFail();

        $this->get('/toko/produk')
            ->assertOk()
            ->assertSee('Input Baju Baru');

        $this->post('/toko/produk', [
            'kategori_id' => $kategori->id,
            'nama' => 'Kemeja Linen ME',
            'harga' => 149000,
            'merek' => 'ME',
            'bahan' => 'Linen',
            'deskripsi' => 'Nyaman dipakai harian',
            'varian' => [
                ['ukuran' => 'M', 'warna' => 'Cream', 'stok' => 12],
                ['ukuran' => 'L', 'warna' => 'Hitam', 'stok' => 8],
            ],
        ])->assertRedirect();

        $produk = Produk::where('nama', 'Kemeja Linen ME')->firstOrFail();
        $this->assertSame(149000, $produk->harga);
        $this->assertCount(2, $produk->varian);

        $varian = $produk->varian->first();
        $this->post(route('portal.toko.varian.stok', $varian), ['stok' => 25])
            ->assertRedirect();
        $this->assertSame(25, $varian->fresh()->stok);

        $this->post(route('portal.toko.produk.toggle', $produk))
            ->assertRedirect();
        $this->assertFalse($produk->fresh()->tersedia);
    }
}
