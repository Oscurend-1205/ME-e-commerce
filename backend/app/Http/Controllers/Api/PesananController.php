<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLogPembayaran;
use App\Models\Pesanan;
use App\Models\VarianProduk;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;

class PesananController extends Controller
{
    use ApiResponse;

    protected function getPelangganId(Request $request): int
    {
        return (int) $request->input('pelanggan_id', 0);
    }

    /**
     * Status tujuan yang boleh diminta pelanggan lewat API.
     * 'dibayar' hanya ditambahkan bila mode simulasi pembayaran aktif di luar produksi.
     */
    public static function statusYangBolehDiubahPelanggan(): array
    {
        $status = ['menunggu_konfirmasi', 'dibatalkan', 'selesai'];

        if (\App\Support\Keamanan::simulasiBayarDiizinkan()) {
            $status[] = 'dibayar';
        }

        return $status;
    }

    /**
     * GET /api/pesanan — Riwayat pesanan (terbaru dulu)
     */
    #[OA\Get(
        path: '/pesanan',
        summary: 'Ambil riwayat pesanan pelanggan (mendukung filter status)',
        tags: ['Pesanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'status', in: 'query', required: false, description: 'Filter satu atau beberapa status dipisah koma (mis. diproses,dikirim)', schema: new OA\Schema(type: 'string')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Riwayat pesanan berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function index(Request $request): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);

        $query = Pesanan::with(['pelanggan', 'kurir', 'metodePembayaran', 'detail.produk', 'retur'])
            ->where('pelanggan_id', $pelangganId);

        // Filter status dinamis (mis: ?status=dikirim atau ?status=diproses,dikirim)
        if ($request->has('status')) {
            $statusParam = $request->input('status');
            if (str_contains($statusParam, ',')) {
                $statuses = array_map('trim', explode(',', $statusParam));
                $query->whereIn('status', $statuses);
            } else {
                $query->where('status', $statusParam);
            }
        }

        $pesanans = $query->orderBy('id', 'desc')->get();

        // Sinkronkan pesanan menunggu_pembayaran (non-COD) ke Midtrans agar status
        // di riwayat pesanan selalu akurat meski webhook terlambat/belum masuk.
        $pendingMidtrans = $pesanans
            ->filter(fn (Pesanan $p): bool => $p->status === 'menunggu_pembayaran' && !$p->isCod())
            ->take(5);

        if ($pendingMidtrans->isNotEmpty()) {
            $paymentCtrl = app(PaymentController::class);
            foreach ($pendingMidtrans as $pending) {
                $paymentCtrl->sinkronkanDariMidtrans($pending);
            }
            $pesanans->each(fn (Pesanan $p) => $p->refresh());
        }

        $data = $pesanans->map(function ($p) {
            return $p->formatLengkap();
        });

        return $this->sukses($data, 'Riwayat pesanan berhasil diambil', 200);
    }

    /**
     * GET /api/pesanan/{id} — Rincian pesanan
     */
    #[OA\Get(
        path: '/pesanan/{id}',
        summary: 'Ambil rincian pesanan milik pelanggan',
        tags: ['Pesanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Rincian pesanan berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Bukan pemilik pesanan'),
            new OA\Response(response: 404, description: 'Pesanan tidak ditemukan'),
        ]
    )]
    public function show(Request $request, int $id): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);
        $pesanan = Pesanan::with(['pelanggan', 'kurir', 'metodePembayaran', 'detail.produk', 'retur'])->find($id);

        if (!$pesanan) {
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        if ($pesanan->status === 'menunggu_pembayaran' && !$pesanan->isCod()) {
            app(PaymentController::class)->sinkronkanDariMidtrans($pesanan);
            $pesanan->refresh();
        }

        if ($pelangganId > 0 && $pesanan->pelanggan_id !== $pelangganId) {
            return $this->gagal('Anda tidak memiliki izin untuk melihat pesanan ini.', 403);
        }

        return $this->sukses($pesanan->formatLengkap(), 'Rincian pesanan berhasil diambil', 200);
    }

    /**
     * PATCH /api/pesanan/{id}/status — Ubah status pesanan dengan validasi transisi & aturan akses
     */
    #[OA\Patch(
        path: '/pesanan/{id}/status',
        summary: 'Ubah status pesanan oleh pelanggan (konfirmasi transfer, batalkan, atau selesaikan)',
        tags: ['Pesanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['status'],
                properties: [
                    new OA\Property(property: 'status', type: 'string', enum: ['menunggu_konfirmasi', 'dibatalkan', 'selesai'], example: 'selesai'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Status pesanan berhasil diperbarui'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Akses ditolak atau bukan pemilik pesanan'),
            new OA\Response(response: 404, description: 'Pesanan tidak ditemukan'),
            new OA\Response(response: 409, description: 'Transisi status tidak diizinkan'),
        ]
    )]
    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);
        $pesanan = Pesanan::with(['pelanggan', 'kurir', 'metodePembayaran', 'detail'])->find($id);

        if (!$pesanan) {
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        if ($pesanan->status === 'menunggu_pembayaran' && !$pesanan->isCod()) {
            app(PaymentController::class)->sinkronkanDariMidtrans($pesanan);
            $pesanan->refresh();
        }

        // 1. Verifikasi kepemilikan pesanan: Pelanggan hanya boleh mengubah pesanan miliknya sendiri
        if ($pelangganId > 0 && $pesanan->pelanggan_id !== $pelangganId) {
            return $this->gagal('Anda tidak memiliki izin untuk mengubah pesanan ini.', 403);
        }

        $validator = Validator::make($request->all(), [
            'status' => 'required|string',
        ], [
            'status.required' => 'Status baru wajib disertakan.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi status gagal.', 422, $validator->errors());
        }

        $statusSaatIni = strtolower($pesanan->status);
        $statusBaru = strtolower(trim($request->input('status')));

        // 2. Aturan Hak Akses (daftar putih): pelanggan hanya boleh mengonfirmasi transfer,
        // membatalkan, atau menyelesaikan pesanan. Status lunas ('dibayar') hanya boleh datang dari
        // Midtrans (callback / cek status); verifikasi, kemas & kirim hanya oleh Admin Filament.
        if (!in_array($statusBaru, self::statusYangBolehDiubahPelanggan(), true)) {
            return $this->gagal(
                "Akses ditolak: status '{$statusBaru}' hanya dapat diatur oleh sistem pembayaran atau Admin di backend.",
                403
            );
        }

        // 3. Hak akses pengguna untuk konfirmasi terima:
        // Konfirmasi 'selesai' hanya dapat dilakukan jika barang saat ini sedang dikirim ('dikirim')
        if ($statusBaru === 'selesai' && $statusSaatIni !== 'dikirim') {
            return $this->gagal(
                "Pesanan belum dapat diselesaikan karena status saat ini masih '{$statusSaatIni}'. Konfirmasi selesai hanya berlaku saat barang dalam proses pengiriman (dikirim).",
                409
            );
        }

        // 3b. Aturan metode pembayaran manual: transfer manual tidak boleh langsung melompat ke 'dibayar'
        if ($statusSaatIni === 'menunggu_pembayaran' && $statusBaru === 'dibayar' && $pesanan->metodePembayaran?->kode === 'transfer_manual') {
            return $this->gagal(
                "Perpindahan status dari 'menunggu_pembayaran' ke 'dibayar' untuk metode transfer manual tidak diizinkan. Pembeli harus melalui 'menunggu_konfirmasi'.",
                409
            );
        }

        // 3c. Aturan pembatalan pesanan oleh pengguna (termasuk pesanan COD):
        // Pengguna hanya boleh membatalkan pesanan SEBELUM diproses oleh admin (status: 'menunggu_pembayaran' atau 'menunggu_verifikasi').
        if ($statusBaru === 'dibatalkan' && !in_array($statusSaatIni, ['menunggu_pembayaran', 'menunggu_verifikasi'])) {
            return $this->gagal(
                "Pesanan tidak dapat dibatalkan karena saat ini sudah berstatus '{$statusSaatIni}'. Pembatalan hanya dapat dilakukan sebelum pesanan diverifikasi atau diproses oleh admin.",
                409
            );
        }

        // 4. Validasi apakah status saat ini memiliki transisi sah
        $pilihanSah = $pesanan->pilihanStatusBerikutnya();

        if (!in_array($statusBaru, $pilihanSah)) {
            $pesanPilihan = empty($pilihanSah)
                ? 'status akhir dan tidak dapat diubah lagi.'
                : 'hanya dapat diubah ke: ' . implode(', ', $pilihanSah) . '.';
            return $this->gagal(
                "Perpindahan status dari '{$statusSaatIni}' ke '{$statusBaru}' tidak diizinkan. Status {$statusSaatIni} {$pesanPilihan}",
                409
            );
        }

        return DB::transaction(function () use ($pesanan, $statusBaru) {
            // Jika pesanan dibatalkan, kembalikan stok varian di dalam transaksi yang sama
            if ($statusBaru === 'dibatalkan') {
                $pesanan->kembalikanStok();
                if ($pesanan->isCod()) {
                    AuditLogPembayaran::catat('cod_dibatalkan', $pesanan, 'tunai_di_tempat', 'Pesanan COD dibatalkan dan stok produk dikembalikan ke sistem');
                }
            }

            if ($statusBaru === 'selesai' && $pesanan->isCod()) {
                AuditLogPembayaran::catat('cod_selesai_lunas', $pesanan, 'tunai_di_tempat', 'Pesanan COD diterima pembeli dan pembayaran tunai berhasil lunas');
            }

            $pesanan->status = $statusBaru;
            $pesanan->save();

            $pesanan->load(['pelanggan', 'kurir', 'metodePembayaran', 'detail.produk', 'retur']);

            return $this->sukses(
                $pesanan->formatLengkap(),
                "Status pesanan berhasil diperbarui menjadi '{$statusBaru}'",
                200
            );
        });
    }
}

