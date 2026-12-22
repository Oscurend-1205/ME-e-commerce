<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Lookbook;
use Illuminate\Http\JsonResponse;
use OpenApi\Attributes as OA;

class LookbookController extends Controller
{
    #[OA\Get(
        path: '/lookbook',
        summary: 'Ambil daftar editorial lookbook aktif (alias: /lookbooks)',
        tags: ['Katalog'],
        responses: [
            new OA\Response(response: 200, description: 'Daftar lookbook berhasil diambil'),
        ]
    )]
    public function index(): JsonResponse
    {
        $items = Lookbook::where('aktif', true)
            ->orderBy('urutan', 'asc')
            ->orderBy('id', 'asc')
            ->get();

        if ($items->isEmpty()) {
            $data = [
                [
                    'id' => 1,
                    'edisi' => 'EDISI 01 // 2026',
                    'judul' => 'Siluet Monokrom Atelier',
                    'subjudul' => 'Eksplorasi potongan bersih, linen bernapas, dan elegansi sehari-hari.',
                    'kutipan' => '“Kesederhanaan adalah wujud kemewahan tertinggi.”',
                    'cerita' => "Koleksi Lookbook ME 2026 memadukan struktur jahitan klasik dengan material katun dan linen pilihan yang ringan di iklim tropis.\n\nSetiap helai dirancang agar mudah dipadupadankan—dari ruang kerja hingga makan malam santai—tanpa kehilangan karakter minimalis khas atelier.",
                    'gambar_utama_url' => url('/api/gambar/hero-banner.jpg'),
                    'galeri_urls' => [
                        url('/api/gambar/1.jpg'),
                        url('/api/gambar/2.jpg'),
                    ],
                    'urutan' => 1,
                ],
            ];
        } else {
            $data = $items->map(fn (Lookbook $l): array => $l->formatApi())->values()->all();
        }

        return response()->json([
            'status' => 'sukses',
            'code' => '200',
            'message' => 'Daftar lookbook berhasil diambil',
            'data' => $data,
        ]);
    }
}
