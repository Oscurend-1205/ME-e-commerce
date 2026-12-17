<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ChatLanjutanTest extends TestCase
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

    private function jadikanTeman(Pelanggan $a, Pelanggan $b): void
    {
        $id = $this->postJson('/api/chat/teman', ['kode_profil' => $b->kode_profil], $this->h($a))->json('data.permintaan_id');
        $this->postJson("/api/chat/teman/permintaan/{$id}/terima", [], $this->h($b))->assertOk();
    }

    /** @return array{0: Pelanggan, 1: Pelanggan, 2: Pelanggan, 3: int} ani(admin), budi, cici, id grup */
    private function grup(): array
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        $cici = $this->buat('Cici');
        $this->jadikanTeman($ani, $budi);
        $this->jadikanTeman($ani, $cici);
        $gid = $this->postJson('/api/chat/percakapan/grup', [
            'nama' => 'Geng ME',
            'anggota_ids' => [$budi->id, $cici->id],
        ], $this->h($ani))->assertCreated()->json('data.id');

        return [$ani, $budi, $cici, $gid];
    }

    public function test_balas_pesan_menyertakan_kutipan_dan_menolak_pesan_percakapan_lain(): void
    {
        [$ani, $budi, , $gid] = $this->grup();
        $asli = $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'Ada diskon besok'], $this->h($ani))->json('data.id');

        $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'Serius?', 'balas_id' => $asli], $this->h($budi))
            ->assertCreated()
            ->assertJsonPath('data.balas_id', $asli)
            ->assertJsonPath('data.balasan.isi', 'Ada diskon besok')
            ->assertJsonPath('data.balasan.pengirim_nama', 'Ani')
            ->assertJsonPath('data.balasan.milik_saya', false);

        $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'x', 'balas_id' => 999999], $this->h($budi))
            ->assertStatus(422);
    }

    public function test_hapus_pesan_hanya_pemilik_atau_admin_grup(): void
    {
        [$ani, $budi, $cici, $gid] = $this->grup();
        $milikBudi = $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'rahasia'], $this->h($budi))->json('data.id');

        // Anggota biasa tidak boleh menghapus pesan orang lain
        $this->deleteJson("/api/chat/percakapan/{$gid}/pesan/{$milikBudi}", [], $this->h($cici))->assertForbidden();

        // Pemilik boleh
        $this->deleteJson("/api/chat/percakapan/{$gid}/pesan/{$milikBudi}", [], $this->h($budi))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/pesan", $this->h($cici))
            ->assertJsonFragment(['id' => $milikBudi, 'dihapus' => true, 'isi' => 'Pesan ini telah dihapus']);

        // Admin grup boleh menghapus pesan anggota
        $milikCici = $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'spam'], $this->h($cici))->json('data.id');
        $this->deleteJson("/api/chat/percakapan/{$gid}/pesan/{$milikCici}", [], $this->h($ani))->assertOk();

        // Pesan sistem tidak bisa dihapus; pratinjau daftar tidak membocorkan isi
        $sistemId = $this->getJson("/api/chat/percakapan/{$gid}/pesan", $this->h($ani))->json('data.0.id');
        $this->deleteJson("/api/chat/percakapan/{$gid}/pesan/{$sistemId}", [], $this->h($ani))->assertNotFound();
        $this->getJson('/api/chat/percakapan', $this->h($ani))
            ->assertJsonPath('data.0.pesan_terakhir.isi', 'Pesan ini telah dihapus');

        // Status memuat id pesan terhapus agar klien lain menyegarkan
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))
            ->assertJsonPath('data.dihapus_ids', [$milikCici, $milikBudi]);
    }

    public function test_status_mengetik_terkirim_dan_dibaca(): void
    {
        [$ani, $budi, $cici, $gid] = $this->grup();
        $pesanId = $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'Halo'], $this->h($ani))->json('data.id');

        // Belum ada yang membuka
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))
            ->assertJsonPath('data.diterima_semua_id', 0)
            ->assertJsonPath('data.dibaca_semua_id', 0);

        // Budi membuka ringkasan -> diterima; Cici belum, jadi belum "diterima semua"
        $this->getJson('/api/chat/ringkasan', $this->h($budi))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))->assertJsonPath('data.diterima_semua_id', 0);

        $this->getJson('/api/chat/ringkasan', $this->h($cici))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))
            ->assertJsonPath('data.diterima_semua_id', $pesanId)
            ->assertJsonPath('data.dibaca_semua_id', 0);

        // Dibaca semua
        $this->getJson("/api/chat/percakapan/{$gid}/pesan", $this->h($budi))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/pesan", $this->h($cici))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))->assertJsonPath('data.dibaca_semua_id', $pesanId);

        // Mengetik
        $this->postJson("/api/chat/percakapan/{$gid}/mengetik", [], $this->h($budi))->assertOk();
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($ani))
            ->assertJsonPath('data.mengetik.0.nama', 'Budi');
        $this->getJson("/api/chat/percakapan/{$gid}/status", $this->h($budi))
            ->assertJsonCount(0, 'data.mengetik');
    }

    public function test_tag_hanya_anggota_percakapan(): void
    {
        [$ani, $budi, , $gid] = $this->grup();
        $luar = $this->buat('Doni');

        $this->postJson("/api/chat/percakapan/{$gid}/pesan", [
            'isi' => '@Budi @Doni cek ini',
            'tag_ids' => [$budi->id, $luar->id, $ani->id],
        ], $this->h($ani))
            ->assertCreated()
            ->assertJsonCount(1, 'data.tag')
            ->assertJsonPath('data.tag.0.nama', 'Budi');
    }

    public function test_admin_menambah_admin_dan_mengubah_profil_grup(): void
    {
        [$ani, $budi, $cici, $gid] = $this->grup();
        Storage::fake('public');
        $json = ['Accept' => 'application/json'];

        // Bukan admin ditolak
        $this->postJson("/api/chat/percakapan/{$gid}/admin", ['anggota_id' => $cici->id], $this->h($budi))->assertForbidden();
        $this->postJson("/api/chat/percakapan/{$gid}/profil", ['nama' => 'Baru'], $this->h($budi))->assertForbidden();

        $this->postJson("/api/chat/percakapan/{$gid}/admin", ['anggota_id' => $budi->id], $this->h($ani))
            ->assertOk()
            ->assertJsonFragment(['id' => $budi->id, 'peran' => 'admin']);
        $this->postJson("/api/chat/percakapan/{$gid}/admin", ['anggota_id' => $budi->id], $this->h($ani))->assertStatus(422);

        // Admin baru dapat mengubah profil: nama, foto, latar
        $respon = $this->post("/api/chat/percakapan/{$gid}/profil", [
            'nama' => 'Geng Baru',
            'foto' => UploadedFile::fake()->image('f.jpg'),
            'latar' => UploadedFile::fake()->image('l.jpg'),
        ], $this->h($budi) + $json)->assertOk();
        $respon->assertJsonPath('data.nama', 'Geng Baru');
        $this->assertNotNull($respon->json('data.foto'));
        $this->assertNotNull($respon->json('data.latar_url'));

        // Hapus latar
        $this->post("/api/chat/percakapan/{$gid}/profil", ['hapus_latar' => 1], $this->h($ani) + $json)
            ->assertOk()
            ->assertJsonPath('data.latar_url', null);

        // Tanpa perubahan ditolak
        $this->postJson("/api/chat/percakapan/{$gid}/profil", [], $this->h($ani))->assertStatus(422);
    }
}
