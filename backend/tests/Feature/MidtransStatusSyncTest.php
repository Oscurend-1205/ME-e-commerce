<?php

namespace Tests\Feature;

use App\Http\Controllers\Api\PaymentController;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Services\MidtransService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MidtransStatusSyncTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_riwayat_pesanan_otomatis_sinkron_dibayar_jika_midtrans_settlement(): void
    {
        $pesanan = Pesanan::whereHas('metodePembayaran', fn ($q) => $q->where('kode', '!=', 'cod'))
            ->firstOrFail();
        $pesanan->forceFill(['status' => 'menunggu_pembayaran'])->saveQuietly();

        $pelanggan = Pelanggan::findOrFail($pesanan->pelanggan_id);
        $token = $pelanggan->buatTokenBaru();

        $mockMidtrans = $this->createMock(MidtransService::class);
        $mockMidtrans->method('getTransactionDetail')
            ->with($pesanan->nomor_pesanan)
            ->willReturn([
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
            ]);

        $paymentCtrl = new class($mockMidtrans) extends PaymentController {
            public function __construct(MidtransService $service)
            {
                $this->midtrans = $service;
            }
        };
        $this->app->instance(PaymentController::class, $paymentCtrl);

        $res = $this->withHeaders(['Authorization' => "Bearer {$token}"])
            ->getJson('/api/pesanan');

        $res->assertOk();
        $item = collect($res->json('data'))->firstWhere('id', $pesanan->id);

        $this->assertNotNull($item);
        $this->assertSame('dibayar', $item['status']);
        $this->assertSame('dibayar', $pesanan->fresh()->status);
    }

    public function test_check_status_capture_tanpa_fraud_status_tetap_dibayar(): void
    {
        $pesanan = Pesanan::whereHas('metodePembayaran', fn ($q) => $q->where('kode', '!=', 'cod'))
            ->firstOrFail();
        $pesanan->forceFill(['status' => 'menunggu_pembayaran'])->saveQuietly();

        $mockMidtrans = $this->createMock(MidtransService::class);
        $mockMidtrans->method('getTransactionDetail')
            ->with($pesanan->nomor_pesanan)
            ->willReturn([
                'transaction_status' => 'capture',
                'fraud_status' => null,
            ]);

        $paymentCtrl = new class($mockMidtrans) extends PaymentController {
            public function __construct(MidtransService $service)
            {
                $this->midtrans = $service;
            }
        };
        $this->app->instance(PaymentController::class, $paymentCtrl);

        $res = $this->getJson("/api/payment/status/{$pesanan->nomor_pesanan}");

        $res->assertOk()
            ->assertJsonPath('data.status_pesanan', 'dibayar');
        $this->assertSame('dibayar', $pesanan->fresh()->status);
    }
}
