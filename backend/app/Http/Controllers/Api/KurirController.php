<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Kurir;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use OpenApi\Attributes as OA;

class KurirController extends Controller
{
    use ApiResponse;

    /**
     * GET /api/kurir — Daftar kurir dan tarif
     */
    #[OA\Get(
        path: '/kurir',
        summary: 'Ambil daftar kurir pengiriman beserta tarif dasar',
        tags: ['Referensi & Ongkir'],
        responses: [
            new OA\Response(response: 200, description: 'Daftar kurir berhasil diambil'),
        ]
    )]
    public function index(): JsonResponse
    {
        $kurir = Kurir::orderBy('tarif', 'asc')->get();

        $data = $kurir->map(function ($k) {
            return [
                'id' => $k->id,
                'nama' => $k->nama,
                'wilayah' => $k->wilayah,
                'tarif' => (int) $k->tarif,
            ];
        });

        return $this->sukses($data, 'Daftar kurir berhasil diambil', 200);
    }
}

