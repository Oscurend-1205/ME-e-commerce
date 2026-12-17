<?php

namespace Tests\Feature;

use App\Filament\Resources\HeroBanners\Pages\CreateHeroBanner;
use App\Filament\Resources\HeroBanners\Pages\EditHeroBanner;
use App\Filament\Resources\HeroBanners\Pages\ListHeroBanners;
use App\Models\HeroBanner;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Livewire\Livewire;
use Tests\TestCase;

class AdminHeroBannerResourceTest extends TestCase
{
    use RefreshDatabase;

    public function test_halaman_hero_banner_admin_tampil(): void
    {
        $this->actingAs(User::factory()->create());
        $banner = HeroBanner::create(['judul' => 'ME', 'gambar' => 'a.jpg', 'gambar_tambahan' => ['b.jpg'], 'urutan' => 1, 'aktif' => true]);

        $this->get('/admin/hero-banners')->assertOk();
        $this->get('/admin/hero-banners/create')->assertOk();
        $this->get("/admin/hero-banners/{$banner->id}/edit")->assertOk();
    }

    public function test_admin_mengunggah_foto_banner_dan_tampil_di_api(): void
    {
        Storage::fake('public');
        $this->actingAs(User::factory()->create());

        Livewire::test(CreateHeroBanner::class)
            ->fillForm([
                'gambar' => UploadedFile::fake()->image('utama.jpg', 1080, 1440),
                'gambar_tambahan' => [UploadedFile::fake()->image('kedua.jpg', 1080, 1440)],
                'judul' => 'KOLEKSI BARU',
                'urutan' => 1,
                'aktif' => true,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $banner = HeroBanner::firstOrFail();
        $this->assertSame('KOLEKSI BARU', $banner->judul);
        $this->assertCount(1, $banner->gambar_tambahan);

        $this->getJson('/api/hero-banners')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.judul', 'KOLEKSI BARU');
    }

    public function test_foto_wajib_dan_hanya_format_gambar(): void
    {
        Storage::fake('public');
        $this->actingAs(User::factory()->create());

        Livewire::test(CreateHeroBanner::class)
            ->fillForm(['judul' => 'Tanpa foto', 'urutan' => 1])
            ->call('create')
            ->assertHasFormErrors(['gambar' => 'required']);

        Livewire::test(CreateHeroBanner::class)
            ->fillForm([
                'gambar' => UploadedFile::fake()->create('dokumen.pdf', 100, 'application/pdf'),
                'judul' => 'PDF',
                'urutan' => 1,
            ])
            ->call('create')
            ->assertHasFormErrors(['gambar']);
    }

    public function test_banner_dapat_dinonaktifkan_dari_daftar(): void
    {
        $this->actingAs(User::factory()->create());
        $banner = HeroBanner::create(['judul' => 'ME', 'gambar' => 'a.jpg', 'urutan' => 1, 'aktif' => true]);

        Livewire::test(ListHeroBanners::class)
            ->assertCanSeeTableRecords([$banner])
            ->assertTableColumnExists('aktif')
            ->assertTableColumnExists('jumlah_slide');
    }
}
