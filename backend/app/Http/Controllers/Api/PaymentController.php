<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLogPembayaran;
use App\Models\Pesanan;
use App\Services\MePayService;
use App\Services\MidtransService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use OpenApi\Attributes as OA;

class PaymentController extends Controller
{
    use ApiResponse;

    protected MidtransService $midtrans;

    public function __construct()
    {
        $this->midtrans = new MidtransService();
    }

    /**
     * POST /api/payment/callback - Callback dari Midtrans setelah pembayaran
     */
    #[OA\Post(
        path: '/payment/callback',
        summary: 'Webhook notifikasi pembayaran Midtrans (verifikasi signature SHA-512)',
        tags: ['Pembayaran'],
        responses: [
            new OA\Response(response: 200, description: 'Callback diproses'),
            new OA\Response(response: 400, description: 'Signature tidak valid'),
        ]
    )]
    public function callback(Request $request): JsonResponse
    {
        $serverKey = config('services.midtrans.server_key', env('MIDTRANS_SERVER_KEY'));

        $orderId = $request->input('order_id');
        $statusCode = $request->input('status_code');
        $grossAmount = $request->input('gross_amount');
        $signatureKey = $request->input('signature_key');
        $transactionStatus = $request->input('transaction_status');
        $fraudStatus = $request->input('fraud_status');
        $paymentType = $request->input('payment_type');

        Log::info('Midtrans callback received', [
            'order_id' => $orderId,
            'status_code' => $statusCode,
            'transaction_status' => $transactionStatus,
            'fraud_status' => $fraudStatus,
            'payment_type' => $paymentType,
        ]);

        // Verifikasi signature
        $hashed = hash('sha512', $orderId . $statusCode . $grossAmount . $serverKey);

        if ($hashed !== $signatureKey) {
            Log::warning('Midtrans callback signature mismatch', [
                'order_id' => $orderId,
                'expected' => $hashed,
                'received' => $signatureKey,
            ]);
            return $this->gagal('Signature tidak valid.', 400);
        }

        // Top up ME Pay memakai order_id berawalan TOPUP- (bukan pesanan toko).
        if (str_starts_with((string) $orderId, MePayService::PREFIX_TOPUP)) {
            app(MePayService::class)->terapkanStatusMidtrans(
                (string) $orderId,
                (string) $transactionStatus,
                $fraudStatus,
                (int) round((float) $grossAmount),
            );

            return $this->sukses(null, 'Callback top up diproses.');
        }

        // Cari pesanan
        $pesanan = Pesanan::where('nomor_pesanan', $orderId)->first();

        if (!$pesanan) {
            Log::warning('Pesanan tidak ditemukan untuk order_id: ' . $orderId);
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        // Update status pesanan berdasarkan transaction status.
        // Hanya transisi yang sah (lihat Pesanan::TRANSISI_SAH) yang boleh diterapkan;
        // callback duplikat/terlambat yang akan memundurkan status diabaikan.
        $statusBaru = $this->tentukanStatusSah($transactionStatus, $fraudStatus);
        $bisaPindah = $statusBaru && (
            $pesanan->bolehPindahKe($statusBaru) ||
            ($pesanan->status === 'menunggu_pembayaran' && $statusBaru === 'dibayar')
        );

        if ($bisaPindah) {
            $statusLama = $pesanan->status;
            $pesanan->update(['status' => $statusBaru]);

            Log::info('Status pesanan diperbarui', [
                'order_id' => $orderId,
                'status_lama' => $statusLama,
                'status_baru' => $statusBaru,
            ]);
        } elseif ($statusBaru) {
            Log::info('Callback diabaikan karena transisi tidak sah', [
                'order_id' => $orderId,
                'status_saat_ini' => $pesanan->status,
                'status_diminta' => $statusBaru,
            ]);
        }

        return $this->sukses(null, 'Callback diproses.');
    }

    /**
     * Petakan transaction status Midtrans ke status pesanan yang sah:
     * menunggu_pembayaran, menunggu_konfirmasi, dibayar, diproses,
     * dikirim, selesai, dibatalkan.
     *
     * Pembayaran online yang berhasil (capture/settlement) langsung ditandai
     * LUNAS ('dibayar') tanpa perlu konfirmasi admin manual — admin cukup
     * memproses pengemasan lewat tombol "Kemas Barang" di Filament.
     * Status di luar daftar (refund dsb.) tidak mengubah status pesanan.
     */
    private function tentukanStatusSah(string $transactionStatus, ?string $fraudStatus): ?string
    {
        switch ($transactionStatus) {
            case 'capture':
                // Pembayaran berhasil ditahan gateway; lanjut bila accept atau tidak ada fraud_status
                return (empty($fraudStatus) || $fraudStatus === 'accept') ? 'dibayar' : 'dibatalkan';
            case 'settlement':
                return 'dibayar';
            case 'pending':
                return 'menunggu_pembayaran';
            case 'deny':
            case 'cancel':
            case 'expire':
                return 'dibatalkan';
            default:
                // refund dsb.: dicatat di log, status pesanan tidak diubah
                return null;
        }
    }

    /**
     * GET /api/payment/status/{orderId} - Cek status pembayaran
     */
    #[OA\Get(
        path: '/payment/status/{orderId}',
        summary: 'Cek status pembayaran pesanan berdasarkan nomor pesanan (sinkron Midtrans)',
        tags: ['Pembayaran'],
        parameters: [
            new OA\Parameter(name: 'orderId', in: 'path', required: true, schema: new OA\Schema(type: 'string', example: 'ME-20261222-0001')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Status pembayaran berhasil dicek'),
            new OA\Response(response: 404, description: 'Pesanan tidak ditemukan'),
        ]
    )]
    public function checkStatus(string $orderId): JsonResponse
    {
        $pesanan = Pesanan::where('nomor_pesanan', $orderId)->first();

        if (!$pesanan) {
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        $this->sinkronkanDariMidtrans($pesanan);

        $isCod = $pesanan->isCod();

        return $this->sukses([
            'order_id' => $pesanan->nomor_pesanan,
            'pesanan_id' => $pesanan->id,
            'status_pesanan' => $pesanan->status,
            'total' => $pesanan->total,
            'is_cod' => $isCod,
            'fallback_cod_tersedia' => !$isCod && $pesanan->status === 'menunggu_pembayaran' && (int) $pesanan->total <= 2500000,
            'created_at' => $pesanan->created_at->format('Y-m-d H:i:s'),
        ], 'Status pembayaran berhasil dicek');
    }

    /**
     * Sinkronkan status pesanan yang masih menunggu_pembayaran langsung dari Midtrans API.
     */
    public function sinkronkanDariMidtrans(Pesanan $pesanan): void
    {
        if ($pesanan->status !== 'menunggu_pembayaran' || $pesanan->isCod()) {
            return;
        }

        try {
            $midtransStatus = $this->midtrans->getTransactionDetail($pesanan->nomor_pesanan);
            if (!$midtransStatus) {
                return;
            }

            $trxStatus = is_object($midtransStatus)
                ? ($midtransStatus->transaction_status ?? null)
                : ($midtransStatus['transaction_status'] ?? null);
            $fraudStatus = is_object($midtransStatus)
                ? ($midtransStatus->fraud_status ?? null)
                : ($midtransStatus['fraud_status'] ?? null);

            if (!$trxStatus) {
                return;
            }

            $statusBaru = $this->tentukanStatusSah((string) $trxStatus, $fraudStatus);
            $bisaPindah = $statusBaru && $statusBaru !== $pesanan->status && (
                $pesanan->bolehPindahKe($statusBaru) ||
                ($pesanan->status === 'menunggu_pembayaran' && $statusBaru === 'dibayar')
            );

            if ($bisaPindah) {
                $pesanan->update(['status' => $statusBaru]);
            }

            if (in_array($trxStatus, ['deny', 'cancel', 'expire', 'failure'], true)) {
                AuditLogPembayaran::catat(
                    jenisKejadian: 'midtrans_error',
                    pesanan: $pesanan,
                    metode: 'midtrans',
                    pesanError: "Status transaksi Midtrans: {$trxStatus}"
                );
            }
        } catch (\Throwable $e) {
            Log::info('Cek status Midtrans silent error: ' . $e->getMessage());
        }
    }

    /**
     * GET /api/payment/status-midtrans - Cek kesehatan konektivitas gateway Midtrans
     */
    #[OA\Get(
        path: '/payment/status-midtrans',
        summary: 'Cek kesehatan konektivitas gateway pembayaran Midtrans',
        tags: ['Pembayaran'],
        responses: [
            new OA\Response(response: 200, description: 'Pemeriksaan status gateway Midtrans berhasil'),
        ]
    )]
    public function statusMidtrans(): JsonResponse
    {
        $health = $this->midtrans->checkHealth();
        return $this->sukses($health, 'Pemeriksaan status gateway Midtrans berhasil.');
    }
}
