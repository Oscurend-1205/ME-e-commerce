<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use App\Models\Pesanan;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KeamananApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        config([
            'keamanan.mode_uts' => false,
            'keamanan.izinkan_id_statis' => false,
        ]);
    }

    private function loginSebagai(Pelanggan $pelanggan): string
    {
        return $pelanggan->buatTokenBaru();
    }

    public function test_header_id_statis_ditolak_saat_mode_statis_mati(): void
    {
        $this->getJson('/api/keranjang', ['X-Pelanggan-Id' => '1'])->assertUnauthorized();
        $this->getJson('/api/pesanan?pelanggan_id=1')->assertUnauthorized();
    }

    public function test_login_mengembalikan_token_yang_disimpan_dalam_bentuk_hash(): void
    {
        $this->postJson('/api/auth/register', [
            'nama' => 'Uji Keamanan',
            'email' => 'uji@contoh.id',
            'password' => 'rahasia123',
        ])->assertCreated();

        $token = $this->postJson('/api/auth/login', [
            'email' => 'uji@contoh.id',
            'password' => 'rahasia123',
        ])->assertOk()->json('data.token');

        $pelanggan = Pelanggan::where('email', 'uji@contoh.id')->firstOrFail();
        $this->assertNotSame($token, $pelanggan->api_token);
        $this->assertSame(Pelanggan::hashToken($token), $pelanggan->api_token);
        $this->assertNotNull($pelanggan->api_token_kedaluwarsa);

        $this->withToken($token)->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'uji@contoh.id');
    }

    public function test_token_kedaluwarsa_ditolak(): void
    {
        $pelanggan = Pelanggan::firstOrFail();
        $token = $this->loginSebagai($pelanggan);
        $pelanggan->forceFill(['api_token_kedaluwarsa' => now()->subMinute()])->save();

        $this->withToken($token)->getJson('/api/auth/me')->assertUnauthorized();
    }

    public function test_logout_mencabut_token(): void
    {
        $token = $this->loginSebagai(Pelanggan::firstOrFail());

        $this->withToken($token)->postJson('/api/auth/logout')->assertOk();
        $this->withToken($token)->getJson('/api/auth/me')->assertUnauthorized();
    }

    public function test_tulis_produk_ditolak_tanpa_kunci_admin(): void
    {
        $token = $this->loginSebagai(Pelanggan::firstOrFail());

        $this->postJson('/api/produk', ['nama' => 'Produk Liar'])->assertForbidden();
        $this->withToken($token)->putJson('/api/produk/1', ['nama' => 'Diubah'])->assertForbidden();
        $this->deleteJson('/api/produk/1', [], ['X-Admin-Key' => 'tebakan'])->assertForbidden();

        $this->assertDatabaseHas('produk', ['id' => 1]);
    }

    public function test_kunci_admin_yang_benar_lolos_ke_controller(): void
    {
        config(['keamanan.kunci_api_admin' => 'kunci-admin-uji']);

        // Payload kosong: lolos middleware lalu ditolak validasi controller (422), bukan 403.
        $this->postJson('/api/produk', [], ['X-Admin-Key' => 'kunci-admin-uji'])
            ->assertUnprocessable();
    }

    public function test_pelanggan_tidak_bisa_menandai_pesanan_sendiri_sebagai_dibayar(): void
    {
        $pesanan = Pesanan::where('status', 'menunggu_pembayaran')->firstOrFail();
        $token = $this->loginSebagai($pesanan->pelanggan);

        foreach (['dibayar', 'menunggu_verifikasi', 'diproses', 'dikirim'] as $status) {
            $this->withToken($token)
                ->patchJson("/api/pesanan/{$pesanan->id}/status", ['status' => $status])
                ->assertForbidden();
        }

        $this->assertSame('menunggu_pembayaran', $pesanan->fresh()->status);
    }

    public function test_simulasi_bayar_tidak_pernah_aktif_di_produksi(): void
    {
        config(['keamanan.izinkan_simulasi_bayar' => true]);
        $this->app['env'] = 'production';

        $this->assertNotContains('dibayar', \App\Http\Controllers\Api\PesananController::statusYangBolehDiubahPelanggan());
    }

    public function test_login_dibatasi_setelah_terlalu_banyak_percobaan(): void
    {
        $payload = ['email' => 'serang@contoh.id', 'password' => 'salah'];

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/login', $payload)->assertUnauthorized();
        }

        $this->postJson('/api/auth/login', $payload)
            ->assertStatus(429)
            ->assertJsonPath('code', '429')
            ->assertHeader('Retry-After');
    }
}
