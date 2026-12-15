<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use App\Models\PerangkatFcm;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PushFcmTest extends TestCase
{
    use RefreshDatabase;

    private function buat(string $nama): Pelanggan
    {
        return Pelanggan::create(['nama' => $nama, 'email' => strtolower($nama) . '@example.test']);
    }

    private function h(Pelanggan $p): array
    {
        return ['X-Pelanggan-Id' => (string) $p->id];
    }

    private function aktifkanFcm(): void
    {
        $kunci = openssl_pkey_new(['private_key_bits' => 2048]);
        if ($kunci === false) {
            $this->markTestSkipped('OpenSSL tidak bisa membuat kunci (set OPENSSL_CONF ke openssl.cnf).');
        }
        openssl_pkey_export($kunci, $pem);
        config(['services.fcm.credentials_base64' => base64_encode(json_encode([
            'project_id' => 'proyek-uji',
            'client_email' => 'uji@proyek-uji.iam.gserviceaccount.com',
            'private_key' => $pem,
        ]))]);
        Cache::forget('fcm_access_token');
    }

    public function test_token_perangkat_berpindah_pemilik_dan_bisa_dilepas(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');

        $this->postJson('/api/chat/perangkat', ['token' => 'tok-1'], $this->h($ani))->assertOk();
        $this->postJson('/api/chat/perangkat', ['token' => 'tok-1'], $this->h($budi))->assertOk();
        $this->assertSame($budi->id, PerangkatFcm::where('token', 'tok-1')->value('pelanggan_id'));

        // Akun lain tidak bisa melepas token milik orang lain
        $this->deleteJson('/api/chat/perangkat', ['token' => 'tok-1'], $this->h($ani))->assertOk();
        $this->assertSame(1, PerangkatFcm::count());
        $this->deleteJson('/api/chat/perangkat', ['token' => 'tok-1'], $this->h($budi))->assertOk();
        $this->assertSame(0, PerangkatFcm::count());

        $this->postJson('/api/chat/perangkat', ['token' => ''], $this->h($ani))->assertStatus(422);
    }

    public function test_pesan_dan_permintaan_teman_memicu_push_ke_penerima_saja(): void
    {
        $this->aktifkanFcm();
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'akses-uji']),
            'fcm.googleapis.com/*' => Http::response(['name' => 'ok']),
        ]);

        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        PerangkatFcm::create(['pelanggan_id' => $ani->id, 'token' => 'tok-ani']);
        PerangkatFcm::create(['pelanggan_id' => $budi->id, 'token' => 'tok-budi']);

        // Ani -> Budi: permintaan teman memicu push ke Budi
        $id = $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($ani))->json('data.permintaan_id');
        Http::assertSent(fn ($r) => str_contains($r->url(), 'proyek-uji/messages:send')
            && $r['message']['token'] === 'tok-budi'
            && $r['message']['data']['tipe'] === 'teman');

        // Budi menerima -> push ke Ani
        $this->postJson("/api/chat/teman/permintaan/{$id}/terima", [], $this->h($budi))->assertOk();
        Http::assertSent(fn ($r) => str_contains($r->url(), 'messages:send') && $r['message']['token'] === 'tok-ani');

        // Pesan Ani -> hanya Budi yang menerima push
        Http::fake([
            'fcm.googleapis.com/*' => Http::response(['name' => 'ok']),
        ]);
        $pid = $this->postJson('/api/chat/percakapan/pribadi', ['teman_id' => $budi->id], $this->h($ani))->json('data.id');
        $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'Halo Budi'], $this->h($ani))->assertStatus(201);
        Http::assertSent(fn ($r) => str_contains($r->url(), 'messages:send')
            && $r['message']['token'] === 'tok-budi'
            && $r['message']['notification']['title'] === 'Ani'
            && $r['message']['notification']['body'] === 'Halo Budi'
            && $r['message']['data']['percakapan_id'] === (string) $pid);
        Http::assertNotSent(fn ($r) => str_contains($r->url(), 'messages:send') && ($r['message']['token'] ?? '') === 'tok-ani'
            && ($r['message']['notification']['body'] ?? '') === 'Halo Budi');
    }

    public function test_tanpa_kredensial_chat_tetap_jalan_tanpa_request_keluar(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        PerangkatFcm::create(['pelanggan_id' => $budi->id, 'token' => 'tok-budi']);

        Http::fake();
        $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($ani))->assertStatus(201);
        Http::assertNothingSent();
    }

    public function test_token_kedaluwarsa_dihapus(): void
    {
        $budi = $this->buat('Budi');
        PerangkatFcm::create(['pelanggan_id' => $budi->id, 'token' => 'tok-mati']);

        $this->aktifkanFcm();
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'akses-uji']),
            'fcm.googleapis.com/*' => Http::response(['error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]]], 404),
        ]);
        $cc = $this->buat('Cici');
        $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($cc))->assertStatus(201);
        $this->assertSame(0, PerangkatFcm::count());
    }
}
