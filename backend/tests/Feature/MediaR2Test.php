<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use App\Models\Produk;
use App\Support\Media;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

/** Penyimpanan media: disk lokal secara bawaan, Cloudflare R2 bila dikonfigurasi lengkap. */
class MediaR2Test extends TestCase
{
    use RefreshDatabase;

    private function aktifkanR2(): void
    {
        config([
            'filesystems.media_disk' => 'r2',
            'filesystems.disks.r2.key' => 'k',
            'filesystems.disks.r2.secret' => 's',
            'filesystems.disks.r2.bucket' => 'b',
            'filesystems.disks.r2.endpoint' => 'https://x.r2.cloudflarestorage.com',
            'filesystems.disks.r2.url' => 'https://cdn.contoh.test/',
        ]);
    }

    public function test_bawaan_memakai_disk_lokal_dan_rute_api(): void
    {
        config(['filesystems.media_disk' => 'public']);

        $this->assertFalse(Media::pakaiR2());
        $this->assertSame('public', Media::disk());
        $this->assertSame(url('/api/gambar/a.jpg'), Media::gambar('produk/a.jpg'));
        $this->assertSame(url('/api/chat/lampiran/b.pdf'), Media::lampiranChat('b.pdf'));
        $this->assertSame('/storage/profil/c.jpg', Media::fotoProfil('profil/c.jpg'));
    }

    public function test_r2_yang_belum_lengkap_kembali_ke_lokal(): void
    {
        config(['filesystems.media_disk' => 'r2', 'filesystems.disks.r2.key' => null]);

        $this->assertFalse(Media::pakaiR2());
        $this->assertSame('public', Media::disk());
    }

    public function test_r2_lengkap_menghasilkan_url_cdn(): void
    {
        $this->aktifkanR2();

        $this->assertSame('r2', Media::disk());
        $this->assertSame('https://cdn.contoh.test/produk/a.jpg', Media::gambar('produk/a.jpg'));
        $this->assertSame('https://cdn.contoh.test/chat/b.pdf', Media::lampiranChat('b.pdf'));
        $this->assertSame('https://cdn.contoh.test/profil/c.jpg', Media::fotoProfil('profil/c.jpg'));
    }

    public function test_url_gambar_produk_memakai_cdn_saat_r2_aktif(): void
    {
        $this->aktifkanR2();
        $produk = new Produk(['gambar' => 'kemeja.jpg']);

        $this->assertSame('https://cdn.contoh.test/produk/kemeja.jpg', $produk->gambar_url);
    }

    public function test_unggah_foto_profil_masuk_ke_r2(): void
    {
        $this->aktifkanR2();
        Storage::fake('r2');
        $p = Pelanggan::create(['nama' => 'Ani', 'email' => 'ani@example.test']);

        $respon = $this->postJson(
            '/api/auth/foto',
            ['foto' => UploadedFile::fake()->image('a.jpg', 200, 200)],
            ['X-Pelanggan-Id' => (string) $p->id],
        );

        $respon->assertOk();
        $foto = $p->fresh()->foto;
        $this->assertStringStartsWith('https://cdn.contoh.test/profil/', $foto);
        Storage::disk('r2')->assertExists('profil/'.basename($foto));
    }

    public function test_rute_gambar_mengarahkan_ke_cdn_bila_berkas_tidak_ada_lokal(): void
    {
        $this->aktifkanR2();

        $this->get('/api/gambar/tidak-ada-di-lokal.jpg')
            ->assertRedirect('https://cdn.contoh.test/produk/tidak-ada-di-lokal.jpg');
    }
}
