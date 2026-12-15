<?php

namespace Tests\Feature;

use App\Models\Kurir;
use App\Models\Pesanan;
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

        // 4. Kurir tandai sudah diterima
        $this->post(route('portal.kurir.selesai', $pesanan))
            ->assertRedirect();

        $pesanan->refresh();
        $this->assertSame('selesai', $pesanan->status);
        $this->assertNotNull($pesanan->selesai_pada);
    }
}
