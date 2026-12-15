<?php

namespace Tests\Feature;

use App\Models\AnggotaPercakapan;
use App\Models\Pelanggan;
use App\Models\Pertemanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ChatTest extends TestCase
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

    public function test_pelanggan_baru_mendapat_kode_profil_unik(): void
    {
        $a = $this->buat('Ani');
        $b = $this->buat('Budi');

        $this->assertMatchesRegularExpression('/^ME[A-Z0-9]{6}$/', $a->kode_profil);
        $this->assertNotSame($a->kode_profil, $b->kode_profil);
        $this->getJson('/api/chat/profil', $this->h($a))->assertOk()->assertJsonPath('data.kode_profil', $a->kode_profil);
    }

    public function test_alur_permintaan_pertemanan_sampai_diterima(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');

        // Cari dengan format bebas (huruf kecil, tanda hubung)
        $this->getJson('/api/chat/cari?kode=' . strtolower(substr($budi->kode_profil, 0, 2) . '-' . substr($budi->kode_profil, 2)), $this->h($ani))
            ->assertOk()
            ->assertJsonPath('data.nama', 'Budi')
            ->assertJsonPath('data.status', 'belum_berteman')
            ->assertJsonMissingPath('data.email');

        $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($ani))
            ->assertCreated()
            ->assertJsonPath('data.status', 'menunggu_konfirmasi');

        // Kirim ulang ditolak
        $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($ani))->assertStatus(409);

        // Muncul di notifikasi Budi
        $permintaanId = $this->getJson('/api/chat/teman/permintaan', $this->h($budi))
            ->assertOk()
            ->assertJsonPath('data.masuk.0.pelanggan.nama', 'Ani')
            ->json('data.masuk.0.id');
        $this->getJson('/api/chat/ringkasan', $this->h($budi))->assertJsonPath('data.permintaan_masuk', 1);

        // Ani tidak bisa menerima permintaannya sendiri
        $this->postJson("/api/chat/teman/permintaan/{$permintaanId}/terima", [], $this->h($ani))->assertNotFound();

        $this->postJson("/api/chat/teman/permintaan/{$permintaanId}/terima", [], $this->h($budi))->assertOk();

        $this->getJson('/api/chat/teman', $this->h($ani))->assertJsonPath('data.0.nama', 'Budi');
        $this->getJson('/api/chat/teman', $this->h($budi))->assertJsonPath('data.0.nama', 'Ani');
        $this->getJson('/api/chat/ringkasan', $this->h($budi))->assertJsonPath('data.permintaan_masuk', 0);
    }

    public function test_saling_meminta_langsung_berteman_dan_tolak_bisa_dikirim_ulang(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        $cici = $this->buat('Cici');

        $this->postJson('/api/chat/teman', ['kode_profil' => $budi->kode_profil], $this->h($ani))->assertCreated();
        $this->postJson('/api/chat/teman', ['kode_profil' => $ani->kode_profil], $this->h($budi))
            ->assertOk()
            ->assertJsonPath('data.status', 'teman');

        $id = $this->postJson('/api/chat/teman', ['kode_profil' => $cici->kode_profil], $this->h($ani))->json('data.permintaan_id');
        $this->postJson("/api/chat/teman/permintaan/{$id}/tolak", [], $this->h($cici))->assertOk();
        $this->assertSame(Pertemanan::DITOLAK, Pertemanan::find($id)->status);

        $this->postJson('/api/chat/teman', ['kode_profil' => $cici->kode_profil], $this->h($ani))->assertCreated();

        $this->postJson('/api/chat/teman', ['kode_profil' => $ani->kode_profil], $this->h($ani))->assertStatus(422);
        $this->postJson('/api/chat/teman', ['kode_profil' => 'MEXXXXXX'], $this->h($ani))->assertNotFound();
    }

    public function test_obrolan_pribadi_hanya_antar_teman_dan_hitungan_belum_dibaca(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        $orangLain = $this->buat('Doni');

        $this->postJson('/api/chat/percakapan/pribadi', ['teman_id' => $budi->id], $this->h($ani))->assertForbidden();

        $this->jadikanTeman($ani, $budi);

        $pid = $this->postJson('/api/chat/percakapan/pribadi', ['teman_id' => $budi->id], $this->h($ani))
            ->assertOk()
            ->assertJsonPath('data.nama', 'Budi')
            ->json('data.id');
        // Membuka lagi dari sisi Budi menghasilkan percakapan yang sama
        $this->postJson('/api/chat/percakapan/pribadi', ['teman_id' => $ani->id], $this->h($budi))->assertJsonPath('data.id', $pid);

        $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'Halo Budi!'], $this->h($ani))
            ->assertCreated()
            ->assertJsonPath('data.milik_saya', true);
        $pesanId = $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'Sudah lihat koleksi baru?'], $this->h($ani))->json('data.id');

        $this->getJson('/api/chat/ringkasan', $this->h($budi))
            ->assertJsonPath('data.belum_dibaca', 2)
            ->assertJsonPath('data.pesan_terbaru.id', $pesanId);
        $this->getJson('/api/chat/percakapan', $this->h($budi))->assertJsonPath('data.0.belum_dibaca', 2);

        $this->getJson("/api/chat/percakapan/{$pid}/pesan", $this->h($budi))
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.isi', 'Halo Budi!')
            ->assertJsonPath('data.0.milik_saya', false);
        $this->getJson('/api/chat/ringkasan', $this->h($budi))->assertJsonPath('data.belum_dibaca', 0);

        // Polling pesan baru
        $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'Belum, nanti ya'], $this->h($budi));
        $this->getJson("/api/chat/percakapan/{$pid}/pesan?setelah_id={$pesanId}", $this->h($ani))
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.isi', 'Belum, nanti ya');

        // Orang luar tidak bisa membaca/mengirim
        $this->getJson("/api/chat/percakapan/{$pid}/pesan", $this->h($orangLain))->assertNotFound();
        $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'nyusup'], $this->h($orangLain))->assertNotFound();

        // Setelah tidak berteman, tidak bisa kirim pesan pribadi lagi
        $this->deleteJson("/api/chat/teman/{$budi->id}", [], $this->h($ani))->assertOk();
        $this->postJson("/api/chat/percakapan/{$pid}/pesan", ['isi' => 'halo?'], $this->h($ani))->assertForbidden();
    }

    public function test_grup_dibuat_dari_teman_dan_admin_mengelola_anggota(): void
    {
        $ani = $this->buat('Ani');
        $budi = $this->buat('Budi');
        $cici = $this->buat('Cici');
        $doni = $this->buat('Doni');

        $this->jadikanTeman($ani, $budi);
        $this->jadikanTeman($ani, $cici);

        // Doni bukan teman Ani
        $this->postJson('/api/chat/percakapan/grup', ['nama' => 'Geng ME', 'anggota_ids' => [$budi->id, $doni->id]], $this->h($ani))
            ->assertStatus(422);

        $gid = $this->postJson('/api/chat/percakapan/grup', ['nama' => 'Geng ME', 'anggota_ids' => [$budi->id]], $this->h($ani))
            ->assertCreated()
            ->assertJsonPath('data.tipe', 'grup')
            ->assertJsonPath('data.peran_saya', 'admin')
            ->assertJsonCount(2, 'data.anggota')
            ->json('data.id');

        // Budi (bukan admin) tidak bisa menambah anggota
        $this->postJson("/api/chat/percakapan/{$gid}/anggota", ['anggota_ids' => [$cici->id]], $this->h($budi))->assertForbidden();
        $this->postJson("/api/chat/percakapan/{$gid}/anggota", ['anggota_ids' => [$cici->id]], $this->h($ani))
            ->assertOk()
            ->assertJsonCount(3, 'data.anggota');

        $this->postJson("/api/chat/percakapan/{$gid}/pesan", ['isi' => 'Halo semua'], $this->h($cici))->assertCreated();
        $this->getJson('/api/chat/percakapan', $this->h($budi))->assertJsonPath('data.0.pesan_terakhir.isi', 'Halo semua');

        // Admin keluar: status admin dipindah ke anggota tertua
        $this->postJson("/api/chat/percakapan/{$gid}/keluar", [], $this->h($ani))->assertOk();
        $this->assertSame('admin', AnggotaPercakapan::where('percakapan_id', $gid)->where('pelanggan_id', $budi->id)->value('peran'));
        $this->getJson("/api/chat/percakapan/{$gid}", $this->h($ani))->assertNotFound();
    }

    public function test_chat_wajib_login(): void
    {
        $this->getJson('/api/chat/teman')->assertUnauthorized();
    }
}
