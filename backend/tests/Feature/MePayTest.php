<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\Kurir;
use App\Models\MetodePembayaran;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Models\TransaksiMePay;
use App\Models\VarianProduk;
use App\Services\MePayService;
use App\Services\MidtransService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MePayTest extends TestCase
{
    use RefreshDatabase;

    private array $header = ['X-Pelanggan-Id' => '1'];

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.midtrans.server_key' => 'kunci-uji']);
        $this->seed(DatabaseSeeder::class);
    }

    private function mockMidtrans(array $metode = []): MidtransService
    {
        $mock = $this->createMock(MidtransService::class);
        foreach ($metode as $nama => $hasil) {
            $mock->method($nama)->willReturn($hasil);
        }
        $this->app->instance(MidtransService::class, $mock);

        return $mock;
    }

    private function isiSaldo(int $nominal, int $pelangganId = 1): void
    {
        app(MePayService::class)->dompet($pelangganId)->update(['saldo' => $nominal]);
    }

    private function saldo(int $pelangganId = 1): int
    {
        return app(MePayService::class)->saldo($pelangganId);
    }

    private function callbackTopup(string $referensi, string $status, string $gross, ?string $signature = null)
    {
        $signature ??= hash('sha512', $referensi.'200'.$gross.'kunci-uji');

        return $this->postJson('/api/payment/callback', [
            'order_id' => $referensi,
            'status_code' => '200',
            'gross_amount' => $gross,
            'signature_key' => $signature,
            'transaction_status' => $status,
            'payment_type' => 'qris',
        ]);
    }

    private function buatTopupQris(int $nominal = 50000): string
    {
        $this->mockMidtrans(['generateQrisTransaction' => [
            'transaction_id' => 'trx-1',
            'qr_url' => 'https://midtrans.test/qr.png',
            'qr_string' => '000201',
            'expired_at' => null,
        ]]);

        return $this->postJson('/api/me-pay/topup', ['nominal' => $nominal, 'metode' => 'qris'], $this->header)
            ->assertCreated()
            ->json('data.referensi');
    }

    // ------------------------------------------------------------ dasar

    public function test_dompet_baru_bersaldo_nol_dan_memuat_batas(): void
    {
        $this->getJson('/api/me-pay', $this->header)
            ->assertOk()
            ->assertJsonPath('data.saldo', 0)
            ->assertJsonPath('data.min_topup', MePayService::MIN_TOPUP)
            ->assertJsonPath('data.bank_va.0.kode', 'bca');
    }

    public function test_endpoint_me_pay_butuh_login(): void
    {
        $this->getJson('/api/me-pay')->assertUnauthorized();
    }

    // ----------------------------------------------------------- top up

    public function test_validasi_nominal_metode_dan_bank(): void
    {
        $this->mockMidtrans();

        $this->postJson('/api/me-pay/topup', ['nominal' => 5000, 'metode' => 'qris'], $this->header)->assertStatus(422);
        $this->postJson('/api/me-pay/topup', ['nominal' => 3000000, 'metode' => 'qris'], $this->header)->assertStatus(422);
        $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'kartu'], $this->header)->assertStatus(422);
        $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'va'], $this->header)->assertStatus(422);
        $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'va', 'bank' => 'xyz'], $this->header)->assertStatus(422);

        $this->assertSame(0, TransaksiMePay::count());
    }

    public function test_topup_qris_dibuat_dan_tagihan_sama_dipakai_ulang(): void
    {
        $referensi = $this->buatTopupQris(50000);

        $this->assertStringStartsWith('TOPUP-', $referensi);
        $this->assertDatabaseHas('transaksi_me_pay', [
            'referensi' => $referensi,
            'status' => 'menunggu',
            'nominal' => 50000,
            'metode' => 'qris',
        ]);
        $this->assertSame(0, $this->saldo(), 'Saldo tidak boleh bertambah sebelum dibayar.');

        $ulang = $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'qris'], $this->header)
            ->assertCreated()
            ->json('data.referensi');
        $this->assertSame($referensi, $ulang);
        $this->assertSame(1, TransaksiMePay::count());
    }

    public function test_topup_virtual_account_menyimpan_nomor_va(): void
    {
        $this->mockMidtrans(['generateVaTransaction' => [
            'transaction_id' => 'trx-va',
            'va_number' => '81234567890',
            'bank' => 'bca',
        ]]);

        $this->postJson('/api/me-pay/topup', ['nominal' => 100000, 'metode' => 'va', 'bank' => 'BCA'], $this->header)
            ->assertCreated()
            ->assertJsonPath('data.va_number', '81234567890')
            ->assertJsonPath('data.bank', 'BCA')
            ->assertJsonPath('data.metode', 'va_bca');
    }

    public function test_gagal_dari_midtrans_menandai_gagal_dan_tidak_menambah_saldo(): void
    {
        $mock = $this->createMock(MidtransService::class);
        $mock->method('generateQrisTransaction')->willThrowException(new \RuntimeException('Midtrans down'));
        $this->app->instance(MidtransService::class, $mock);

        $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'qris'], $this->header)
            ->assertStatus(503);

        $this->assertDatabaseHas('transaksi_me_pay', ['status' => 'gagal']);
        $this->assertSame(0, $this->saldo());
    }

    public function test_topup_tidak_boleh_melewati_batas_saldo(): void
    {
        $this->mockMidtrans();
        $this->isiSaldo(MePayService::MAKS_SALDO - 10000);

        $this->postJson('/api/me-pay/topup', ['nominal' => 50000, 'metode' => 'qris'], $this->header)
            ->assertStatus(422);
    }

    // ---------------------------------------------------------- webhook

    public function test_webhook_settlement_mengkredit_saldo_sekali_saja(): void
    {
        $referensi = $this->buatTopupQris(50000);

        $this->callbackTopup($referensi, 'settlement', '50000.00')->assertOk();
        $this->assertSame(50000, $this->saldo());
        $this->assertDatabaseHas('transaksi_me_pay', [
            'referensi' => $referensi,
            'status' => 'berhasil',
            'saldo_sesudah' => 50000,
        ]);

        // Midtrans mengirim notifikasi yang sama berulang kali.
        $this->callbackTopup($referensi, 'settlement', '50000.00')->assertOk();
        $this->callbackTopup($referensi, 'settlement', '50000.00')->assertOk();
        $this->assertSame(50000, $this->saldo());
    }

    public function test_webhook_dengan_signature_salah_ditolak(): void
    {
        $referensi = $this->buatTopupQris(50000);

        $this->callbackTopup($referensi, 'settlement', '50000.00', 'signature-palsu')->assertStatus(400);
        $this->assertSame(0, $this->saldo());
    }

    public function test_webhook_dengan_nominal_berbeda_tidak_mengkredit(): void
    {
        $referensi = $this->buatTopupQris(50000);

        $this->callbackTopup($referensi, 'settlement', '999999.00')->assertOk();

        $this->assertSame(0, $this->saldo());
        $this->assertDatabaseHas('transaksi_me_pay', ['referensi' => $referensi, 'status' => 'menunggu']);
    }

    public function test_webhook_expire_menandai_kedaluwarsa_tanpa_saldo(): void
    {
        $referensi = $this->buatTopupQris(50000);

        $this->callbackTopup($referensi, 'expire', '50000.00')->assertOk();

        $this->assertDatabaseHas('transaksi_me_pay', ['referensi' => $referensi, 'status' => 'kedaluwarsa']);
        $this->assertSame(0, $this->saldo());
    }

    public function test_pembayaran_terlambat_setelah_kedaluwarsa_tetap_dikredit(): void
    {
        $referensi = $this->buatTopupQris(50000);
        $this->callbackTopup($referensi, 'expire', '50000.00')->assertOk();

        $this->callbackTopup($referensi, 'settlement', '50000.00')->assertOk();

        $this->assertSame(50000, $this->saldo());
    }

    // ---------------------------------------------------------- polling

    public function test_polling_status_menyinkronkan_dari_midtrans(): void
    {
        $referensi = $this->buatTopupQris(75000);

        $this->mockMidtrans(['getTransactionDetail' => [
            'transaction_status' => 'settlement',
            'gross_amount' => '75000.00',
        ]]);

        $this->getJson('/api/me-pay/topup/'.$referensi, $this->header)
            ->assertOk()
            ->assertJsonPath('data.status', 'berhasil')
            ->assertJsonPath('data.saldo', 75000);

        // Polling berikutnya tidak menggandakan saldo.
        $this->getJson('/api/me-pay/topup/'.$referensi, $this->header)->assertOk();
        $this->assertSame(75000, $this->saldo());
    }

    public function test_status_topup_milik_pelanggan_lain_tidak_bisa_dilihat(): void
    {
        $referensi = $this->buatTopupQris(50000);
        $lain = Pelanggan::create(['nama' => 'Lain', 'email' => 'lain-mepay@example.test', 'password' => 'rahasia123']);

        $this->getJson('/api/me-pay/topup/'.$referensi, ['X-Pelanggan-Id' => (string) $lain->id])
            ->assertNotFound();
    }

    // --------------------------------------------------------- checkout

    private function siapkanCheckout(int $varianProdukId = 1): array
    {
        $varian = VarianProduk::where('produk_id', $varianProdukId)->firstOrFail();
        $item = Keranjang::create([
            'pelanggan_id' => 1,
            'produk_id' => $varianProdukId,
            'varian_id' => $varian->id,
            'jumlah' => 1,
        ]);

        return [$item, $varian];
    }

    private function checkoutMePay(Keranjang $item, string $kunci): \Illuminate\Testing\TestResponse
    {
        return $this->postJson('/api/checkout', [
            'nama' => 'Auril Aditya',
            'alamat' => 'Jalan Merdeka No. 10, Bandung',
            'kurir_id' => Kurir::firstOrFail()->id,
            'metode_pembayaran_id' => MetodePembayaran::where('kode', 'me_pay')->firstOrFail()->id,
            'item_keranjang_ids' => [$item->id],
        ], $this->header + ['X-Kunci-Idempoten' => $kunci]);
    }

    public function test_me_pay_tersedia_sebagai_metode_pembayaran(): void
    {
        $kode = collect($this->getJson('/api/metode-pembayaran')->assertOk()->json('data'))->pluck('kode');

        $this->assertTrue($kode->contains('me_pay'));
    }

    public function test_checkout_dengan_me_pay_memotong_saldo_dan_langsung_lunas(): void
    {
        $this->isiSaldo(5000000);
        [$item, $varian] = $this->siapkanCheckout();
        $stokAwal = $varian->stok;

        $respons = $this->checkoutMePay($item, 'kunci-me-pay-1')->assertCreated();

        $total = $respons->json('data.total');
        $pesananId = $respons->json('data.id');

        $this->assertGreaterThan(0, $total);
        $this->assertSame(5000000 - $total, $this->saldo());
        $respons->assertJsonPath('data.saldo_me_pay', 5000000 - $total);

        $this->assertSame('dibayar', Pesanan::findOrFail($pesananId)->status);
        $this->assertSame($stokAwal - 1, $varian->fresh()->stok);
        $this->assertDatabaseMissing('keranjang', ['id' => $item->id]);
        $this->assertDatabaseHas('transaksi_me_pay', [
            'jenis' => 'pembayaran',
            'arah' => 'keluar',
            'status' => 'berhasil',
            'nominal' => $total,
            'pesanan_id' => $pesananId,
        ]);
    }

    public function test_checkout_me_pay_saldo_kurang_ditolak_dan_tidak_mengubah_apa_pun(): void
    {
        $this->isiSaldo(1000);
        [$item, $varian] = $this->siapkanCheckout();
        $stokAwal = $varian->stok;
        $jumlahPesanan = Pesanan::count();

        $this->checkoutMePay($item, 'kunci-me-pay-kurang')
            ->assertStatus(409)
            ->assertJsonPath('status', 'gagal');

        $this->assertSame(1000, $this->saldo());
        $this->assertSame($jumlahPesanan, Pesanan::count());
        $this->assertSame($stokAwal, $varian->fresh()->stok);
        $this->assertDatabaseHas('keranjang', ['id' => $item->id]);
        $this->assertSame(0, TransaksiMePay::where('jenis', 'pembayaran')->count());
    }

    public function test_checkout_me_pay_dengan_kunci_idempoten_sama_tidak_memotong_dua_kali(): void
    {
        $this->isiSaldo(5000000);
        [$item] = $this->siapkanCheckout();

        $pertama = $this->checkoutMePay($item, 'kunci-me-pay-ganda')->assertCreated();
        $saldoSetelah = $this->saldo();

        $this->checkoutMePay($item, 'kunci-me-pay-ganda')->assertOk();

        $this->assertSame($saldoSetelah, $this->saldo());
        $this->assertSame(1, TransaksiMePay::where('jenis', 'pembayaran')->count());
        $this->assertSame($pertama->json('data.id'), Pesanan::latest('id')->first()->id);
    }

    public function test_pembatalan_pesanan_me_pay_mengembalikan_saldo_sekali(): void
    {
        $this->isiSaldo(5000000);
        [$item] = $this->siapkanCheckout();
        $respons = $this->checkoutMePay($item, 'kunci-me-pay-refund')->assertCreated();
        $total = $respons->json('data.total');

        $pesanan = Pesanan::findOrFail($respons->json('data.id'));
        $pesanan->update(['status' => 'diproses']);
        $this->assertSame(5000000 - $total, $this->saldo());

        $pesanan->update(['status' => 'dibatalkan']);

        $this->assertSame(5000000, $this->saldo());
        $this->assertDatabaseHas('transaksi_me_pay', [
            'jenis' => 'refund',
            'arah' => 'masuk',
            'nominal' => $total,
            'referensi' => 'REFUND-'.$pesanan->nomor_pesanan,
        ]);

        // Pemanggilan refund berulang (mis. observer terpicu lagi) tidak menggandakan saldo.
        app(MePayService::class)->refundPesanan($pesanan->fresh());
        $this->assertSame(5000000, $this->saldo());
        $this->assertSame(1, TransaksiMePay::where('jenis', 'refund')->count());
    }

    public function test_pembatalan_pesanan_non_me_pay_tidak_menyentuh_saldo(): void
    {
        $this->isiSaldo(20000);
        $pesanan = Pesanan::where('pelanggan_id', 1)->firstOrFail();
        $pesanan->update(['status' => 'dibatalkan']);

        $this->assertSame(20000, $this->saldo());
        $this->assertSame(0, TransaksiMePay::where('jenis', 'refund')->count());
    }

    // ---------------------------------------------------------- riwayat

    public function test_riwayat_menampilkan_mutasi_terbaru_dulu(): void
    {
        $referensi = $this->buatTopupQris(2000000);
        $this->callbackTopup($referensi, 'settlement', '2000000.00')->assertOk();
        [$item] = $this->siapkanCheckout();
        $this->checkoutMePay($item, 'kunci-me-pay-riwayat')->assertCreated();

        $data = $this->getJson('/api/me-pay/riwayat', $this->header)->assertOk()->json('data');

        $this->assertSame(['pembayaran', 'topup'], collect($data['transaksi'])->pluck('jenis')->take(2)->all());
        $this->assertSame(1, $data['halaman']);
    }

    public function test_admin_dapat_menambah_dan_mengurangi_saldo_dengan_jejak_audit(): void
    {
        $pelanggan = Pelanggan::findOrFail(1);
        $this->isiSaldo(10000);
        $svc = app(MePayService::class);

        $tambah = $svc->aturSaldoAdmin($pelanggan, 'masuk', 25000, 'Top up tidak masuk', 7, 'Admin A');
        $this->assertSame(35000, $this->saldo());
        $this->assertSame(35000, $tambah->saldo_sesudah);
        $this->assertSame('penyesuaian', $tambah->jenis);
        $this->assertSame('Admin A', $tambah->payload['admin_nama']);

        $kurang = $svc->aturSaldoAdmin($pelanggan, 'keluar', 5000, 'Koreksi salah kredit', 7, 'Admin A');
        $this->assertSame(30000, $this->saldo());
        $this->assertSame('keluar', $kurang->arah);
        $this->assertNotSame($tambah->referensi, $kurang->referensi);
    }

    public function test_admin_tidak_bisa_membuat_saldo_minus_atau_tanpa_alasan(): void
    {
        $pelanggan = Pelanggan::findOrFail(1);
        $this->isiSaldo(1000);
        $svc = app(MePayService::class);

        foreach ([
            ['keluar', 2000, 'Koreksi'],
            ['masuk', 0, 'Koreksi'],
            ['masuk', 5000, '   '],
            ['lainnya', 5000, 'Koreksi'],
        ] as [$arah, $nominal, $alasan]) {
            try {
                $svc->aturSaldoAdmin($pelanggan, $arah, $nominal, $alasan);
                $this->fail("Seharusnya ditolak: $arah $nominal");
            } catch (\App\Exceptions\MePayException) {
                // diharapkan
            }
        }

        $this->assertSame(1000, $this->saldo());
        $this->assertSame(0, TransaksiMePay::where('jenis', 'penyesuaian')->count());
    }

    public function test_penyesuaian_admin_tampil_di_riwayat_pelanggan(): void
    {
        app(MePayService::class)->aturSaldoAdmin(Pelanggan::findOrFail(1), 'masuk', 20000, 'Kompensasi');

        $data = $this->getJson('/api/me-pay/riwayat', $this->header)->assertOk()->json('data');
        $this->assertSame('penyesuaian', $data['transaksi'][0]['jenis']);
        $this->assertSame(20000, $data['transaksi'][0]['nominal']);
    }

    public function test_aksi_atur_saldo_di_panel_admin_berfungsi(): void
    {
        $this->actingAs(\App\Models\User::factory()->create());
        $this->isiSaldo(10000);
        $dompet = \App\Models\DompetMePay::where('pelanggan_id', 1)->firstOrFail();

        \Livewire\Livewire::test(\App\Filament\Resources\DompetMePays\Pages\ListDompetMePays::class)
            ->callAction(
                \Filament\Actions\Testing\TestAction::make('atur_saldo')->table($dompet),
                ['arah' => 'masuk', 'nominal' => 15000, 'alasan' => 'Kendala top up'],
            )
            ->assertNotified();

        $this->assertSame(25000, $this->saldo());
    }
}
