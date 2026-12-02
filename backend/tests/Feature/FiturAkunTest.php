<?php

namespace Tests\Feature;

use App\Mail\KodeResetPasswordMail;
use App\Models\Keranjang;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Models\ResetPasswordPelanggan;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class FiturAkunTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        config(['keamanan.izinkan_id_statis' => false]);
    }

    // ---------------------------------------------------------------- Lacak resi

    public function test_rincian_pesanan_menampilkan_nomor_resi_dan_tautan_lacak(): void
    {
        $pesanan = Pesanan::firstOrFail();
        $pesanan->forceFill(['status' => 'dikirim', 'nomor_resi' => 'JNE0012345678', 'dikirim_pada' => now()])->save();
        $token = $pesanan->pelanggan->buatTokenBaru();

        $this->withToken($token)->getJson("/api/pesanan/{$pesanan->id}")
            ->assertOk()
            ->assertJsonPath('data.nomor_resi', 'JNE0012345678')
            ->assertJsonPath('data.url_lacak', 'https://cekresi.com/?noresi=JNE0012345678');
    }

    public function test_pesanan_tanpa_resi_mengembalikan_null(): void
    {
        $pesanan = Pesanan::firstOrFail();
        $token = $pesanan->pelanggan->buatTokenBaru();

        $this->withToken($token)->getJson("/api/pesanan/{$pesanan->id}")
            ->assertOk()
            ->assertJsonPath('data.nomor_resi', null)
            ->assertJsonPath('data.url_lacak', null);
    }

    // ---------------------------------------------------------------- Mode UTS

    public function test_mode_uts_menyalakan_kelonggaran_tugas(): void
    {
        config(['keamanan.mode_uts' => true]);

        $this->getJson('/api/keranjang', ['X-Pelanggan-Id' => '1'])->assertOk();
        // CRUD produk tanpa X-Admin-Key: lolos ke validasi controller (422), bukan 403
        $this->postJson('/api/produk', [])->assertUnprocessable();
        $this->assertContains('dibayar', \App\Http\Controllers\Api\PesananController::statusYangBolehDiubahPelanggan());
    }

    public function test_mode_uts_tidak_pernah_aktif_di_produksi(): void
    {
        config(['keamanan.mode_uts' => true, 'keamanan.izinkan_id_statis' => true]);
        $this->app['env'] = 'production';

        $this->getJson('/api/keranjang', ['X-Pelanggan-Id' => '1'])->assertUnauthorized();
        $this->postJson('/api/produk', [])->assertForbidden();
    }
}
