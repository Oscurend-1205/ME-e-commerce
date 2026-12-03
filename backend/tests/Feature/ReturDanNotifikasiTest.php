<?php

namespace Tests\Feature;

use App\Filament\Resources\ReturPesanans\Pages\ListReturPesanans;
use App\Mail\NotifikasiPesananMail;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Models\ReturPesanan;
use App\Models\User;
use App\Models\VarianProduk;
use Database\Seeders\DatabaseSeeder;
use Filament\Actions\Testing\TestAction;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Livewire\Livewire;
use Tests\TestCase;

class ReturDanNotifikasiTest extends TestCase
{
    use RefreshDatabase;

    private Pelanggan $pelanggan;
    private string $token;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        config(['keamanan.izinkan_id_statis' => false]);

        $this->pelanggan = Pelanggan::create([
            'nama' => 'Pembeli Retur',
            'email' => 'retur@contoh.id',
            'password' => 'rahasia123',
        ]);
        $this->token = $this->pelanggan->buatTokenBaru();
    }

    private function pesananMilikPelanggan(string $status = 'dikirim'): Pesanan
    {
        $contoh = Pesanan::with('detail')->firstOrFail();
        $pesanan = $contoh->replicate(['selesai_pada']);
        $pesanan->fill([
            'nomor_pesanan' => 'ORD-UJI-' . uniqid(),
            'kunci_idempoten' => 'uji-' . uniqid(),
            'pelanggan_id' => $this->pelanggan->id,
            'status' => $status,
        ])->save();

        foreach ($contoh->detail as $item) {
            $pesanan->detail()->create($item->only([
                'produk_id', 'varian_id', 'nama_produk', 'ukuran', 'warna', 'harga_satuan', 'jumlah', 'subtotal',
            ]));
        }

        return $pesanan->fresh();
    }

    private function dataRetur(array $ubah = []): array
    {
        return array_merge([
            'alasan' => 'ukuran_tidak_sesuai',
            'keterangan' => 'Ukuran M terlalu kecil dibanding tabel ukuran.',
            'nama_bank' => 'BCA',
            'nomor_rekening' => '1234567890',
            'nama_pemilik_rekening' => 'Pembeli Retur',
        ], $ubah);
    }

    // ------------------------------------------------------------ Email transaksi

    public function test_email_terkirim_saat_status_pesanan_berubah(): void
    {
        Mail::fake();
        $pesanan = $this->pesananMilikPelanggan('diproses');
        Mail::assertQueued(NotifikasiPesananMail::class, fn ($m) => $m->jenis === 'dibuat');

        $pesanan->update(['status' => 'dikirim', 'nomor_resi' => 'JNE123']);

        Mail::assertQueued(NotifikasiPesananMail::class, function (NotifikasiPesananMail $mail) use ($pesanan) {
            return $mail->jenis === 'dikirim'
                && $mail->pesanan->is($pesanan)
                && $mail->hasTo('retur@contoh.id');
        });
    }

    public function test_email_tidak_dikirim_untuk_perubahan_tanpa_ganti_status(): void
    {
        $pesanan = $this->pesananMilikPelanggan('diproses');
        Mail::fake();

        $pesanan->update(['catatan' => 'catatan baru']);

        Mail::assertNothingQueued();
    }

    public function test_email_tidak_dikirim_ke_akun_yang_sudah_dihapus(): void
    {
        $pesanan = $this->pesananMilikPelanggan('diproses');
        $this->pelanggan->forceFill(['dihapus_pada' => now()])->save();
        Mail::fake();

        $pesanan->update(['status' => 'dikirim']);

        Mail::assertNothingQueued();
    }

    public function test_status_selesai_mencatat_waktu_selesai(): void
    {
        $pesanan = $this->pesananMilikPelanggan('dikirim');

        $this->withToken($this->token)
            ->patchJson("/api/pesanan/{$pesanan->id}/status", ['status' => 'selesai'])
            ->assertOk()
            ->assertJsonPath('data.retur_tersedia', true);

        $this->assertNotNull($pesanan->fresh()->selesai_pada);
    }

    // ------------------------------------------------------------ Retur pelanggan

    public function test_pelanggan_dapat_mengajukan_retur_pesanan_selesai(): void
    {
        Mail::fake();
        $pesanan = $this->pesananMilikPelanggan('selesai');

        $this->withToken($this->token)
            ->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())
            ->assertCreated()
            ->assertJsonPath('data.status', 'diajukan')
            ->assertJsonPath('data.nomor_rekening', '••••••7890');

        Mail::assertQueued(NotifikasiPesananMail::class, fn ($m) => $m->jenis === 'retur_diajukan');

        $this->withToken($this->token)
            ->getJson("/api/pesanan/{$pesanan->id}")
            ->assertJsonPath('data.retur.status', 'diajukan')
            ->assertJsonPath('data.retur_tersedia', false);
    }

    public function test_retur_ditolak_bila_pesanan_belum_selesai(): void
    {
        $pesanan = $this->pesananMilikPelanggan('dikirim');

        $this->withToken($this->token)
            ->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())
            ->assertStatus(409);
    }

    public function test_retur_ditolak_bila_lewat_batas_waktu(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');
        $pesanan->forceFill(['selesai_pada' => now()->subDays(ReturPesanan::BATAS_HARI + 1)])->saveQuietly();

        $this->withToken($this->token)
            ->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())
            ->assertStatus(409);
    }

    public function test_retur_hanya_sekali_per_pesanan(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');

        $this->withToken($this->token)->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())->assertCreated();
        $this->withToken($this->token)->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())->assertStatus(409);

        $this->assertSame(1, ReturPesanan::count());
    }

    public function test_retur_pesanan_milik_orang_lain_ditolak(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');
        $lain = Pelanggan::create(['nama' => 'Lain', 'email' => 'lain@contoh.id', 'password' => 'rahasia123']);

        $this->withToken($lain->buatTokenBaru())
            ->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())
            ->assertForbidden();
    }

    public function test_validasi_data_retur(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');

        $this->withToken($this->token)
            ->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur([
                'alasan' => 'iseng',
                'keterangan' => 'pendek',
                'nomor_rekening' => '12ab',
            ]))
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['alasan', 'keterangan', 'nomor_rekening']]);
    }

    // ------------------------------------------------------------ Retur admin

    public function test_alur_admin_setujui_terima_barang_dan_refund(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');
        $this->withToken($this->token)->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())->assertCreated();
        $retur = ReturPesanan::firstOrFail();
        $item = $pesanan->detail()->firstOrFail();
        $stokAwal = VarianProduk::findOrFail($item->varian_id)->stok;

        Mail::fake();
        $this->actingAs(User::factory()->create());

        Livewire::test(ListReturPesanans::class)
            ->callAction(TestAction::make('setujui')->table($retur), ['catatan' => 'Kirim ke gudang Sleman'])
            ->assertHasNoFormErrors();
        $this->assertSame('disetujui', $retur->fresh()->status);

        Livewire::test(ListReturPesanans::class)
            ->callAction(TestAction::make('terima_barang')->table($retur));
        $this->assertSame('barang_diterima', $retur->fresh()->status);
        $this->assertSame($stokAwal + $item->jumlah, VarianProduk::findOrFail($item->varian_id)->stok);

        Livewire::test(ListReturPesanans::class)
            ->callAction(TestAction::make('refund')->table($retur), ['jumlah_refund' => $pesanan->total + 1])
            ->assertHasFormErrors(['jumlah_refund']);

        Livewire::test(ListReturPesanans::class)
            ->callAction(TestAction::make('refund')->table($retur), ['jumlah_refund' => $pesanan->subtotal, 'catatan' => 'TRF-001'])
            ->assertHasNoFormErrors();

        $retur->refresh();
        $this->assertSame('dana_dikembalikan', $retur->status);
        $this->assertSame((int) $pesanan->subtotal, $retur->jumlah_refund);
        $this->assertNotNull($retur->dana_dikembalikan_pada);

        foreach (['retur_disetujui', 'retur_barang_diterima', 'retur_dana_dikembalikan'] as $jenis) {
            Mail::assertQueued(NotifikasiPesananMail::class, fn ($m) => $m->jenis === $jenis);
        }
    }

    public function test_admin_tolak_wajib_alasan_dan_transisi_tidak_sah_ditolak(): void
    {
        $pesanan = $this->pesananMilikPelanggan('selesai');
        $this->withToken($this->token)->postJson("/api/pesanan/{$pesanan->id}/retur", $this->dataRetur())->assertCreated();
        $retur = ReturPesanan::firstOrFail();
        $this->actingAs(User::factory()->create());

        Livewire::test(ListReturPesanans::class)
            ->callAction(TestAction::make('tolak')->table($retur), ['catatan' => ''])
            ->assertHasFormErrors(['catatan' => 'required']);

        $this->expectException(\DomainException::class);
        $retur->pindahStatus('dana_dikembalikan', null, 1000);
    }

    public function test_email_transaksi_dapat_dirender(): void
    {
        $pesanan = $this->pesananMilikPelanggan('dikirim');
        $pesanan->update(['nomor_resi' => 'JNE999']);

        $html = (new NotifikasiPesananMail($pesanan, 'dikirim'))->render();

        $this->assertStringContainsString('Pesanan Dikirim', $html);
        $this->assertStringContainsString('JNE999', $html);
        $this->assertStringContainsString($pesanan->nomor_pesanan, $html);
    }
}
