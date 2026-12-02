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

    private function buatPelanggan(string $email = 'akun@contoh.id', string $password = 'rahasia123'): Pelanggan
    {
        return Pelanggan::create([
            'nama' => 'Pelanggan Uji',
            'email' => $email,
            'password' => $password,
        ]);
    }

    // ---------------------------------------------------------------- Hapus akun

    public function test_hapus_akun_menganonimkan_data_dan_mempertahankan_pesanan(): void
    {
        $pelanggan = Pelanggan::whereHas('pesanan')->firstOrFail();
        $pelanggan->forceFill(['email' => 'hapus@contoh.id', 'password' => 'rahasia123'])->save();
        // Selesaikan pesanan berjalan agar akun boleh dihapus
        $pelanggan->pesanan()->update(['status' => 'selesai']);
        $jumlahPesanan = $pelanggan->pesanan()->count();
        $token = $pelanggan->buatTokenBaru();

        $this->withToken($token)->deleteJson('/api/auth/akun', ['password' => 'rahasia123'])->assertOk();

        $pelanggan->refresh();
        $this->assertTrue($pelanggan->sudahDihapus());
        $this->assertSame('Akun Dihapus', $pelanggan->nama);
        $this->assertStringEndsWith('@akun-dihapus.invalid', $pelanggan->email);
        $this->assertNull($pelanggan->no_telp);
        $this->assertSame(0, Keranjang::where('pelanggan_id', $pelanggan->id)->count());
        $this->assertSame($jumlahPesanan, Pesanan::where('pelanggan_id', $pelanggan->id)->count());

        // Token mati, login dengan email lama gagal, email bisa didaftarkan ulang
        $this->withToken($token)->getJson('/api/auth/me')->assertUnauthorized();
        $this->postJson('/api/auth/login', ['email' => 'hapus@contoh.id', 'password' => 'rahasia123'])->assertUnauthorized();
        $this->postJson('/api/auth/register', [
            'nama' => 'Daftar Ulang',
            'email' => 'hapus@contoh.id',
            'password' => 'rahasia123',
        ])->assertCreated();
    }

    public function test_hapus_akun_ditolak_bila_password_salah(): void
    {
        $pelanggan = $this->buatPelanggan();
        $token = $pelanggan->buatTokenBaru();

        $this->withToken($token)->deleteJson('/api/auth/akun', ['password' => 'salah-total'])->assertUnprocessable();
        $this->assertFalse($pelanggan->fresh()->sudahDihapus());
    }

    public function test_hapus_akun_ditolak_bila_masih_ada_pesanan_berjalan(): void
    {
        $pesanan = Pesanan::where('status', 'menunggu_pembayaran')->firstOrFail();
        $pelanggan = $pesanan->pelanggan;
        $pelanggan->forceFill(['password' => 'rahasia123'])->save();
        $token = $pelanggan->buatTokenBaru();

        $this->withToken($token)->deleteJson('/api/auth/akun', ['password' => 'rahasia123'])->assertConflict();
        $this->assertFalse($pelanggan->fresh()->sudahDihapus());
    }

    public function test_akun_terhapus_tidak_bisa_dipakai_lewat_id_statis(): void
    {
        config(['keamanan.mode_uts' => true]);
        $pelanggan = $this->buatPelanggan();
        $pelanggan->forceFill(['dihapus_pada' => now()])->save();

        $this->getJson('/api/keranjang', ['X-Pelanggan-Id' => (string) $pelanggan->id])->assertUnauthorized();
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
