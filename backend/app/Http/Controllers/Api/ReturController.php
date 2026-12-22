<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pesanan;
use App\Models\ReturPesanan;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use OpenApi\Attributes as OA;

/**
 * Retur & refund oleh pelanggan. Retur berlaku untuk seluruh pesanan, maksimal
 * ReturPesanan::BATAS_HARI hari setelah pesanan selesai. Keputusan, penerimaan barang,
 * dan pengembalian dana dilakukan admin di panel Filament.
 */
class ReturController extends Controller
{
    use ApiResponse;

    /**
     * POST /api/pesanan/{id}/retur — Ajukan retur
     */
    #[OA\Post(
        path: '/pesanan/{id}/retur',
        summary: 'Ajukan retur & pengembalian dana untuk pesanan yang sudah selesai',
        tags: ['Retur'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['alasan', 'keterangan', 'nama_bank', 'nomor_rekening', 'nama_pemilik_rekening'],
                properties: [
                    new OA\Property(property: 'alasan', type: 'string', example: 'barang_rusak'),
                    new OA\Property(property: 'keterangan', type: 'string', example: 'Jahitan pada bagian lengan robek saat diterima.'),
                    new OA\Property(property: 'nama_bank', type: 'string', example: 'BCA'),
                    new OA\Property(property: 'nomor_rekening', type: 'string', example: '1234567890'),
                    new OA\Property(property: 'nama_pemilik_rekening', type: 'string', example: 'Budi Santoso'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Pengajuan retur berhasil dikirim'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Bukan pemilik pesanan'),
            new OA\Response(response: 404, description: 'Pesanan tidak ditemukan'),
            new OA\Response(response: 409, description: 'Pesanan sudah diretur, belum selesai, atau melewati batas waktu'),
            new OA\Response(response: 422, description: 'Validasi pengajuan retur gagal'),
        ]
    )]
    public function store(Request $request, int $id): JsonResponse
    {
        $pelangganId = (int) $request->input('pelanggan_id', 0);

        $validator = Validator::make($request->all(), [
            'alasan' => ['required', Rule::in(array_keys(ReturPesanan::ALASAN))],
            'keterangan' => 'required|string|min:10|max:1000',
            'nama_bank' => 'required|string|max:60',
            'nomor_rekening' => 'required|string|regex:/^[0-9]{6,20}$/',
            'nama_pemilik_rekening' => 'required|string|max:100',
        ], [
            'alasan.required' => 'Pilih alasan retur.',
            'alasan.in' => 'Alasan retur tidak dikenal.',
            'keterangan.required' => 'Jelaskan kendala barang yang diterima.',
            'keterangan.min' => 'Keterangan minimal 10 karakter.',
            'nama_bank.required' => 'Nama bank wajib diisi untuk pengembalian dana.',
            'nomor_rekening.required' => 'Nomor rekening wajib diisi.',
            'nomor_rekening.regex' => 'Nomor rekening harus 6–20 digit angka.',
            'nama_pemilik_rekening.required' => 'Nama pemilik rekening wajib diisi.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi pengajuan retur gagal.', 422, $validator->errors());
        }

        return DB::transaction(function () use ($request, $id, $pelangganId) {
            // Kunci baris pesanan agar dua pengajuan bersamaan tidak lolos keduanya.
            $pesanan = Pesanan::lockForUpdate()->find($id);

            if (!$pesanan) {
                return $this->gagal('Pesanan tidak ditemukan.', 404);
            }

            if ($pesanan->pelanggan_id !== $pelangganId) {
                return $this->gagal('Anda tidak memiliki izin untuk meretur pesanan ini.', 403);
            }

            if ($pesanan->retur()->exists()) {
                return $this->gagal('Pesanan ini sudah pernah diajukan retur.', 409);
            }

            if ($pesanan->status !== 'selesai') {
                return $this->gagal('Retur hanya dapat diajukan untuk pesanan yang sudah selesai (barang diterima).', 409);
            }

            if (!$pesanan->bisaDiretur()) {
                return $this->gagal(
                    'Batas waktu pengajuan retur (' . ReturPesanan::BATAS_HARI . ' hari setelah pesanan selesai) sudah lewat.',
                    409
                );
            }

            $retur = ReturPesanan::create([
                'pesanan_id' => $pesanan->id,
                'pelanggan_id' => $pelangganId,
                'alasan' => $request->input('alasan'),
                'keterangan' => trim($request->input('keterangan')),
                'nama_bank' => trim($request->input('nama_bank')),
                'nomor_rekening' => $request->input('nomor_rekening'),
                'nama_pemilik_rekening' => trim($request->input('nama_pemilik_rekening')),
                'status' => 'diajukan',
            ]);

            return $this->sukses($retur->format(), 'Pengajuan retur berhasil dikirim.', 201);
        });
    }

    /**
     * GET /api/pesanan/{id}/retur — Status retur pesanan
     */
    #[OA\Get(
        path: '/pesanan/{id}/retur',
        summary: 'Lihat status pengajuan retur pesanan',
        tags: ['Retur'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Status retur berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Bukan pemilik pesanan'),
            new OA\Response(response: 404, description: 'Pesanan atau pengajuan retur tidak ditemukan'),
        ]
    )]
    public function show(Request $request, int $id): JsonResponse
    {
        $pelangganId = (int) $request->input('pelanggan_id', 0);
        $pesanan = Pesanan::with('retur')->find($id);

        if (!$pesanan) {
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        if ($pesanan->pelanggan_id !== $pelangganId) {
            return $this->gagal('Anda tidak memiliki izin untuk melihat retur pesanan ini.', 403);
        }

        if (!$pesanan->retur) {
            return $this->gagal('Pesanan ini belum memiliki pengajuan retur.', 404);
        }

        return $this->sukses($pesanan->retur->format(), 'Status retur berhasil diambil.');
    }
}
