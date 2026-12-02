<?php

namespace Tests\Feature;

use App\Filament\Resources\Pesanans\Pages\ListPesanans;
use App\Models\Pesanan;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Filament\Actions\Testing\TestAction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class AdminKirimPesananTest extends TestCase
{
    use RefreshDatabase;

    private function pesananDiproses(): Pesanan
    {
        $this->seed(DatabaseSeeder::class);
        $pesanan = Pesanan::firstOrFail();
        $pesanan->forceFill(['status' => 'diproses', 'nomor_resi' => null])->save();

        return $pesanan;
    }

    public function test_kirim_ke_kurir_menyimpan_nomor_resi(): void
    {
        $pesanan = $this->pesananDiproses();
        $this->actingAs(User::factory()->create());

        Livewire::test(ListPesanans::class)
            ->callAction(TestAction::make('kirim')->table($pesanan), ['nomor_resi' => 'jne0012345678'])
            ->assertHasNoFormErrors();

        $pesanan->refresh();
        $this->assertSame('dikirim', $pesanan->status);
        $this->assertSame('JNE0012345678', $pesanan->nomor_resi);
        $this->assertNotNull($pesanan->dikirim_pada);
    }

    public function test_kirim_ke_kurir_wajib_nomor_resi(): void
    {
        $pesanan = $this->pesananDiproses();
        $this->actingAs(User::factory()->create());

        Livewire::test(ListPesanans::class)
            ->callAction(TestAction::make('kirim')->table($pesanan), ['nomor_resi' => ''])
            ->assertHasFormErrors(['nomor_resi' => 'required']);

        $this->assertSame('diproses', $pesanan->fresh()->status);
    }
}
