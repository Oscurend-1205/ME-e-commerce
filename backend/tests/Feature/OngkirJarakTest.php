<?php

namespace Tests\Feature;

use App\Services\RajaOngkirService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class OngkirJarakTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_tarif_ongkir_proporsional_terhadap_jarak_dan_berat(): void
    {
        $mock = $this->createPartialMock(RajaOngkirService::class, ['cekOngkir']);
        $mock->method('cekOngkir')->willReturn([
            'status' => false,
            'message' => 'Simulasi offline',
        ]);
        $this->app->instance(RajaOngkirService::class, $mock);

        // Dekat: Bandung (-6.9175, 107.6191) -> Cimahi (-6.8722, 107.5425) ~9 km
        $resDekat = $this->postJson('/api/ongkir', [
            'destination' => '23',
            'weight' => 1000,
            'destination_lat' => -6.8722,
            'destination_lng' => 107.5425,
        ]);
        $resDekat->assertOk();
        $tarifDekat = (int) $resDekat->json('data.0.tarif');

        // Jauh: Bandung -> Surabaya (-7.2575, 112.7521) ~568 km
        $resJauh = $this->postJson('/api/ongkir', [
            'destination' => '444',
            'weight' => 1000,
            'destination_lat' => -7.2575,
            'destination_lng' => 112.7521,
        ]);
        $resJauh->assertOk();
        $tarifJauh = (int) $resJauh->json('data.0.tarif');

        $this->assertGreaterThan($tarifDekat, $tarifJauh);

        // Berat 2kg harus lebih mahal dari 1kg untuk jarak yang sama
        $resBerat = $this->postJson('/api/ongkir', [
            'destination' => '444',
            'weight' => 2000,
            'destination_lat' => -7.2575,
            'destination_lng' => 112.7521,
        ]);
        $resBerat->assertOk();
        $this->assertGreaterThan($tarifJauh, (int) $resBerat->json('data.0.tarif'));
    }
}
