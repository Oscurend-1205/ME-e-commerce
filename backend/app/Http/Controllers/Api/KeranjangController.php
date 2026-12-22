<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Keranjang;
use App\Models\VarianProduk;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;

class KeranjangController extends Controller
{
    use ApiResponse;

    protected function getPelangganId(Request $request): int
    {
        // Ambil dari middleware auth.pelanggan yang sudah menyuntikkan pelanggan_id
        return (int) $request->input('pelanggan_id', 0);
    }

    /**
     * GET /api/keranjang — Isi keranjang dan subtotal dari server
     */
    #[OA\Get(
        path: '/keranjang',
        summary: 'Ambil isi keranjang pelanggan dan subtotal dari server',
        tags: ['Keranjang'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Data keranjang berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function index(Request $request): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);

        $items = Keranjang::with(['produk', 'varian'])
            ->where('pelanggan_id', $pelangganId)
            ->get();

        $subtotal = 0;
        $itemsData = [];

        foreach ($items as $item) {
            $formatted = $item->formatItem();
            $subtotal += $formatted['subtotal_item'];
            $itemsData[] = $formatted;
        }

        $data = [
            'items' => $itemsData,
            'subtotal' => $subtotal,
        ];

        return $this->sukses($data, 'Data keranjang berhasil diambil', 200);
    }

    /**
     * POST /api/keranjang — Tambah item ke keranjang per varian
     */
    #[OA\Post(
        path: '/keranjang',
        summary: 'Tambah item ke keranjang per varian produk',
        tags: ['Keranjang'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['produk_id', 'varian_id', 'jumlah'],
                properties: [
                    new OA\Property(property: 'produk_id', type: 'integer', example: 1),
                    new OA\Property(property: 'varian_id', type: 'integer', example: 2),
                    new OA\Property(property: 'jumlah', type: 'integer', minimum: 1, example: 1),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Item berhasil ditambahkan ke keranjang'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 409, description: 'Produk tidak tersedia atau stok tidak mencukupi'),
            new OA\Response(response: 422, description: 'Validasi item keranjang gagal'),
        ]
    )]
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'produk_id' => 'required|exists:produk,id',
            'varian_id' => 'required|exists:varian_produk,id',
            'jumlah' => 'required|integer|min:1',
        ], [
            'produk_id.required' => 'ID produk wajib diisi.',
            'varian_id.required' => 'ID varian produk wajib diisi.',
            'jumlah.min' => 'Jumlah item minimal 1.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi item keranjang gagal.', 422, $validator->errors());
        }

        $pelangganId = $this->getPelangganId($request);
        $produkId = (int) $request->input('produk_id');
        $varianId = (int) $request->input('varian_id');
        $jumlah = (int) $request->input('jumlah');

        $varian = VarianProduk::with('produk')->find($varianId);

        if (!$varian || $varian->produk_id !== $produkId) {
            return $this->gagal('Varian tidak sesuai dengan produk yang dipilih.', 422);
        }

        // Cek apakah produk aktif
        if (!$varian->produk->tersedia) {
            return $this->gagal('Produk ini sedang tidak tersedia untuk dibeli.', 409);
        }

        return DB::transaction(function () use ($pelangganId, $produkId, $varianId, $jumlah) {
            $varianLocked = VarianProduk::where('id', $varianId)->lockForUpdate()->first();
            if (!$varianLocked) {
                return $this->gagal('Varian produk tidak ditemukan.', 404);
            }

            $itemAda = Keranjang::where('pelanggan_id', $pelangganId)
                ->where('varian_id', $varianId)
                ->lockForUpdate()
                ->first();
            $jumlahTotal = $jumlah + ($itemAda?->jumlah ?? 0);

            if ($varianLocked->stok < $jumlahTotal) {
                return $this->gagal(
                    "Stok ukuran {$varianLocked->ukuran} warna {$varianLocked->warna} tidak mencukupi (tersedia: {$varianLocked->stok}, diminta: {$jumlahTotal}).",
                    409
                );
            }

            if ($itemAda) {
                $itemAda->jumlah += $jumlah;
                $itemAda->save();
                $itemResult = $itemAda;
            } else {
                $itemResult = Keranjang::create([
                    'pelanggan_id' => $pelangganId,
                    'produk_id' => $produkId,
                    'varian_id' => $varianId,
                    'jumlah' => $jumlah,
                ]);
            }

            $itemResult->load(['produk', 'varian']);

            return $this->sukses($itemResult->formatItem(), 'Item berhasil ditambahkan ke keranjang.', 201);
        });
    }

    /**
     * PUT /api/keranjang/{id} — Ubah jumlah atau varian item keranjang
     */
    #[OA\Put(
        path: '/keranjang/{id}',
        summary: 'Ubah jumlah atau varian item di keranjang',
        tags: ['Keranjang'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                properties: [
                    new OA\Property(property: 'jumlah', type: 'integer', minimum: 1, example: 2),
                    new OA\Property(property: 'varian_id', type: 'integer', example: 3),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Item keranjang berhasil diperbarui'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Item keranjang tidak ditemukan'),
            new OA\Response(response: 409, description: 'Stok varian tidak mencukupi'),
            new OA\Response(response: 422, description: 'Data tidak valid'),
        ]
    )]
    public function update(Request $request, int $id): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);
        $item = Keranjang::where('pelanggan_id', $pelangganId)->find($id);

        if (!$item) {
            return $this->gagal('Item keranjang tidak ditemukan.', 404);
        }

        $validator = Validator::make($request->all(), [
            'jumlah' => 'sometimes|integer|min:1',
            'varian_id' => 'sometimes|integer|exists:varian_produk,id',
        ], [
            'jumlah.integer' => 'Jumlah item harus berupa angka.',
            'jumlah.min' => 'Jumlah item harus minimal 1.',
            'varian_id.exists' => 'Varian produk tidak valid.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Data tidak valid.', 422, $validator->errors());
        }

        $jumlahBaru = $request->has('jumlah') ? (int) $request->input('jumlah') : $item->jumlah;
        $varianIdBaru = $request->has('varian_id') ? (int) $request->input('varian_id') : $item->varian_id;

        return DB::transaction(function () use ($item, $jumlahBaru, $varianIdBaru, $pelangganId) {
            $itemLocked = Keranjang::where('id', $item->id)->lockForUpdate()->first();
            if (!$itemLocked) {
                return $this->gagal('Item keranjang tidak ditemukan.', 404);
            }

            $varianBaru = VarianProduk::where('id', $varianIdBaru)->lockForUpdate()->first();
            if (!$varianBaru || $varianBaru->produk_id !== $itemLocked->produk_id) {
                return $this->gagal('Varian tidak sesuai dengan produk ini.', 422);
            }

            $itemLain = $varianIdBaru === $itemLocked->varian_id
                ? null
                : Keranjang::where('pelanggan_id', $pelangganId)
                    ->where('varian_id', $varianIdBaru)
                    ->where('id', '!=', $itemLocked->id)
                    ->lockForUpdate()
                    ->first();
            $jumlahTotal = $jumlahBaru + ($itemLain?->jumlah ?? 0);

            if ($varianBaru->stok < $jumlahTotal) {
                return $this->gagal(
                    "Stok varian {$varianBaru->ukuran} - {$varianBaru->warna} tidak mencukupi (tersedia: {$varianBaru->stok}, diminta: {$jumlahTotal}).",
                    409
                );
            }

            if ($itemLain) {
                $itemLain->jumlah += $jumlahBaru;
                $itemLain->save();
                $itemLocked->delete();
                $itemLain->load(['produk', 'varian']);

                return $this->sukses($itemLain->formatItem(), 'Varian berhasil diperbarui dan digabungkan di keranjang', 200);
            }

            $itemLocked->jumlah = $jumlahBaru;
            $itemLocked->varian_id = $varianIdBaru;
            $itemLocked->save();
            $itemLocked->load(['produk', 'varian']);

            return $this->sukses($itemLocked->formatItem(), 'Item keranjang berhasil diperbarui', 200);
        });
    }

    /**
     * DELETE /api/keranjang/{id} — Hapus satu item keranjang
     */
    #[OA\Delete(
        path: '/keranjang/{id}',
        summary: 'Hapus satu item dari keranjang',
        tags: ['Keranjang'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Item berhasil dihapus dari keranjang'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Item keranjang tidak ditemukan'),
        ]
    )]
    public function destroy(Request $request, int $id): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);
        $item = Keranjang::where('pelanggan_id', $pelangganId)->find($id);

        if (!$item) {
            return $this->gagal('Item keranjang tidak ditemukan.', 404);
        }

        return DB::transaction(function () use ($item) {
            $item->delete();

            return $this->sukses(null, 'Item berhasil dihapus dari keranjang', 200);
        });
    }
}
