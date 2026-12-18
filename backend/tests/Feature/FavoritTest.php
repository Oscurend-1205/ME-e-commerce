<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FavoritTest extends TestCase
{
    use RefreshDatabase;

    private array $header = ['X-Pelanggan-Id' => '1'];

    public function test_tambah_hapus_dan_daftar_favorit(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->postJson('/api/favorit/1', [], $this->header)->assertCreated();
        $this->postJson('/api/favorit/1', [], $this->header)->assertCreated(); // idempoten
        $this->postJson('/api/favorit/2', [], $this->header)->assertCreated();

        $this->getJson('/api/favorit', $this->header)
            ->assertOk()
            ->assertJsonPath('data.produk_ids', [2, 1]);

        $this->deleteJson('/api/favorit/1', [], $this->header)->assertOk();

        $this->getJson('/api/favorit', $this->header)
            ->assertJsonPath('data.produk_ids', [2]);
    }

    public function test_sinkron_menggabungkan_dan_mengabaikan_produk_tak_dikenal(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->postJson('/api/favorit/2', [], $this->header)->assertCreated();

        $hasil = $this->postJson('/api/favorit/sinkron', ['produk_ids' => [1, 2, 999999]], $this->header)
            ->assertOk()
            ->json('data.produk_ids');

        sort($hasil);
        $this->assertSame([1, 2], $hasil);
    }

    public function test_produk_tidak_ada_ditolak_dan_favorit_terpisah_per_akun(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->postJson('/api/favorit/999999', [], $this->header)->assertNotFound();

        $this->postJson('/api/favorit/1', [], $this->header)->assertCreated();
        $lain = Pelanggan::create([
            'nama' => 'Pengguna Lain',
            'email' => 'lain@example.test',
            'password' => 'rahasia123',
        ]);

        $this->getJson('/api/favorit', ['X-Pelanggan-Id' => (string) $lain->id])
            ->assertOk()
            ->assertJsonPath('data.produk_ids', []);
    }
}
