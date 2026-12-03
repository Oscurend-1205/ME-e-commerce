<?php

namespace Tests\Feature;

use App\Filament\Resources\Pesanans\PesananResource;
use App\Filament\Widgets\RingkasanToko;
use App\Models\Pesanan;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class AdminPanelStandarTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        $this->actingAs(User::factory()->create());
    }

    public function test_dashboard_dan_semua_halaman_daftar_dapat_dibuka(): void
    {
        $this->get('/admin')->assertOk();

        foreach (Filament::getPanel('admin')->getResources() as $resource) {
            $this->get($resource::getUrl('index'))
                ->assertOk()
                ->assertDontSee('number_format');
        }
    }

    public function test_urutan_menu_tidak_bentrok_dalam_satu_grup(): void
    {
        $urutan = [];
        foreach (Filament::getPanel('admin')->getResources() as $resource) {
            $kunci = $resource::getNavigationGroup() . '#' . $resource::getNavigationSort();
            $this->assertArrayNotHasKey($kunci, $urutan, "{$resource} bentrok dengan " . ($urutan[$kunci] ?? ''));
            $urutan[$kunci] = $resource;
        }
    }

    public function test_tabel_pesanan_memakai_format_rupiah_dan_tanggal_standar(): void
    {
        $pesanan = Pesanan::firstOrFail();

        $this->get(PesananResource::getUrl('index'))
            ->assertSee(\Illuminate\Support\Number::currency($pesanan->total, 'IDR', 'id', 0))
            ->assertSee($pesanan->created_at->translatedFormat('d M Y H:i'));
    }

    public function test_widget_ringkasan_toko_tampil(): void
    {
        Livewire::test(RingkasanToko::class)
            ->assertSee('Pendapatan bulan ini')
            ->assertSee('Perlu ditindak')
            ->assertSee('Varian stok menipis');
    }

    public function test_badge_menu_pesanan_menghitung_pesanan_perlu_tindakan(): void
    {
        Pesanan::query()->update(['status' => 'selesai']);
        $this->assertNull(PesananResource::getNavigationBadge());

        Pesanan::firstOrFail()->forceFill(['status' => 'diproses'])->saveQuietly();
        $this->assertSame('1', PesananResource::getNavigationBadge());
    }
}
