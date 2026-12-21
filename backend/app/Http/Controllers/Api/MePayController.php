<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\MePayException;
use App\Http\Controllers\Controller;
use App\Models\Pelanggan;
use App\Models\TransaksiMePay;
use App\Services\MePayService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;

class MePayController extends Controller
{
    use ApiResponse;

    public function __construct(private MePayService $mePay)
    {
    }

    /** GET /api/me-pay — saldo, batas top up, bank VA, dan beberapa transaksi terakhir. */
    #[OA\Get(
        path: '/me-pay',
        summary: 'Ambil saldo ME Pay, batas top up, bank VA & riwayat terakhir',
        tags: ['ME Pay'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Data ME Pay berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function index(Request $request): JsonResponse
    {
        $pelangganId = (int) $request->input('pelanggan_id');

        $this->mePay->tandaiKedaluwarsa($pelangganId);

        $terakhir = TransaksiMePay::where('pelanggan_id', $pelangganId)
            ->orderByDesc('id')
            ->limit(5)
            ->get()
            ->map->format();

        return $this->sukses([
            'saldo' => $this->mePay->saldo($pelangganId),
            'min_topup' => MePayService::MIN_TOPUP,
            'maks_topup' => MePayService::MAKS_TOPUP,
            'maks_saldo' => MePayService::MAKS_SALDO,
            'bank_va' => collect(MePayService::BANK_VA)
                ->map(fn (string $nama, string $kode) => ['kode' => $kode, 'nama' => $nama])
                ->values(),
            'transaksi_terakhir' => $terakhir,
        ], 'Data ME Pay berhasil diambil');
    }

    /** GET /api/me-pay/riwayat?page=1 — riwayat mutasi (terbaru dulu). */
    public function riwayat(Request $request): JsonResponse
    {
        $pelangganId = (int) $request->input('pelanggan_id');

        $this->mePay->tandaiKedaluwarsa($pelangganId);

        $hal = TransaksiMePay::where('pelanggan_id', $pelangganId)
            ->orderByDesc('id')
            ->paginate(20);

        return $this->sukses([
            'transaksi' => collect($hal->items())->map->format()->values(),
            'halaman' => $hal->currentPage(),
            'total_halaman' => $hal->lastPage(),
            'total' => $hal->total(),
        ], 'Riwayat ME Pay berhasil diambil');
    }

    /** POST /api/me-pay/topup — {nominal, metode: qris|va, bank?: bca|bni|bri} */
    public function topup(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nominal' => 'required|integer',
            'metode' => 'required|in:qris,va',
            'bank' => 'required_if:metode,va|nullable|string|max:10',
        ], [
            'nominal.required' => 'Nominal top up wajib diisi.',
            'nominal.integer' => 'Nominal top up harus berupa angka bulat.',
            'metode.required' => 'Metode top up wajib dipilih.',
            'metode.in' => 'Metode top up hanya QRIS atau Virtual Account.',
            'bank.required_if' => 'Pilih bank Virtual Account.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi top up gagal.', 422, $validator->errors());
        }

        $pelanggan = Pelanggan::findOrFail((int) $request->input('pelanggan_id'));

        try {
            $trx = $this->mePay->buatTopup(
                $pelanggan,
                (int) $request->input('nominal'),
                (string) $request->input('metode'),
                $request->input('bank'),
            );
        } catch (MePayException $e) {
            return $this->gagal($e->getMessage(), $e->statusHttp());
        }

        return $this->sukses($trx->format(), 'Tagihan top up berhasil dibuat. Silakan selesaikan pembayaran.', 201);
    }

    /** GET /api/me-pay/topup/{referensi} — status top up (sekaligus sinkron ke Midtrans). */
    public function statusTopup(Request $request, string $referensi): JsonResponse
    {
        $pelangganId = (int) $request->input('pelanggan_id');

        $trx = TransaksiMePay::where('referensi', $referensi)
            ->where('pelanggan_id', $pelangganId)
            ->where('jenis', TransaksiMePay::JENIS_TOPUP)
            ->first();

        if (! $trx) {
            return $this->gagal('Top up tidak ditemukan.', 404);
        }

        $trx = $this->mePay->sinkronkanTopup($trx);

        return $this->sukses(
            $trx->format() + ['saldo' => $this->mePay->saldo($pelangganId)],
            'Status top up berhasil dicek',
        );
    }
}
