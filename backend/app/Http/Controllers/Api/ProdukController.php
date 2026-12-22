<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DetailPesanan;
use App\Models\Kategori;
use App\Models\Produk;
use App\Models\VarianProduk;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;

class ProdukController extends Controller
{
    use ApiResponse;

    /**
     * GET /api/produk — Daftar produk dengan filter kategori dan pencarian
     */
    #[OA\Get(
        path: '/produk',
        summary: 'Daftar produk dengan filter kategori & pencarian',
        tags: ['Katalog'],
        parameters: [
            new OA\Parameter(name: 'kategori', in: 'query', required: false, schema: new OA\Schema(type: 'string')),
            new OA\Parameter(name: 'cari', in: 'query', required: false, schema: new OA\Schema(type: 'string')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Daftar produk berhasil diambil'),
        ]
    )]
    public function index(Request $request): JsonResponse
    {
        $query = Produk::with(['kategori', 'varian', 'fotos']);

        // Filter kategori (?kategori=)
        if ($request->filled('kategori')) {
            $namaKategori = $request->input('kategori');
            $query->whereHas('kategori', function ($q) use ($namaKategori) {
                $q->where('nama', 'like', "%{$namaKategori}%");
            });
        }

        // Pencarian nama (?cari=)
        if ($request->filled('cari')) {
            $cari = $request->input('cari');
            $query->where('nama', 'like', "%{$cari}%");
        }

        $daftarProduk = $query->orderBy('id', 'desc')->get();

        $data = $daftarProduk->map(function ($p) {
            return $p->formatRingkas();
        });

        return $this->sukses($data, 'Daftar produk berhasil diambil', 200);
    }

    /**
     * GET /api/produk/{id} — Rincian produk lengkap beserta varian
     */
    #[OA\Get(
        path: '/produk/{id}',
        summary: 'Rincian produk lengkap beserta daftar varian',
        tags: ['Katalog'],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Rincian produk berhasil diambil'),
            new OA\Response(response: 404, description: 'Produk tidak ditemukan'),
        ]
    )]
    public function show(int $id): JsonResponse
    {
        $produk = Produk::with(['kategori', 'varian', 'fotos'])->find($id);

        if (! $produk) {
            return $this->gagal('Produk tidak ditemukan.', 404);
        }

        return $this->sukses($produk->formatRincian(), 'Rincian produk berhasil diambil', 200);
    }

    /**
     * POST /api/produk — Tambah produk baru beserta daftar varian awal
     */
    #[OA\Post(
        path: '/produk',
        summary: 'Tambah produk baru beserta varian (khusus admin)',
        tags: ['Katalog'],
        security: [['adminKey' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['nama', 'harga', 'kategori', 'bahan', 'merek', 'varian'],
                properties: [
                    new OA\Property(property: 'nama', type: 'string', example: 'Kemeja Linen Atelier'),
                    new OA\Property(property: 'harga', type: 'integer', example: 350000),
                    new OA\Property(property: 'harga_coret', type: 'integer', nullable: true, example: 420000),
                    new OA\Property(property: 'label', type: 'array', items: new OA\Items(type: 'string', enum: ['eksklusif', 'populer', 'flash_sale']), nullable: true),
                    new OA\Property(property: 'kategori', type: 'string', example: 'Atasan'),
                    new OA\Property(property: 'bahan', type: 'string', example: '100% Linen'),
                    new OA\Property(property: 'merek', type: 'string', example: 'ME Atelier'),
                    new OA\Property(property: 'deskripsi', type: 'string', nullable: true),
                    new OA\Property(property: 'tersedia', type: 'boolean', example: true),
                    new OA\Property(property: 'gambar', type: 'string', nullable: true),
                    new OA\Property(
                        property: 'varian',
                        type: 'array',
                        items: new OA\Items(
                            required: ['ukuran', 'warna', 'stok'],
                            properties: [
                                new OA\Property(property: 'ukuran', type: 'string', example: 'M'),
                                new OA\Property(property: 'warna', type: 'string', example: 'Putih Gading'),
                                new OA\Property(property: 'stok', type: 'integer', example: 15),
                            ]
                        )
                    ),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Produk berhasil ditambahkan'),
            new OA\Response(response: 401, description: 'X-Admin-Key tidak valid'),
            new OA\Response(response: 422, description: 'Validasi formulir gagal'),
        ]
    )]
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama' => 'required|string|max:255',
            'harga' => 'required|integer|min:1',
            'harga_coret' => 'nullable|integer|gt:harga',
            'label' => 'nullable|array|max:2',
            'label.*' => 'string|distinct|in:eksklusif,populer,flash_sale',
            'kategori' => 'required|string',
            'bahan' => 'required|string|max:255',
            'merek' => 'required|string|max:255',
            'deskripsi' => 'nullable|string',
            'tersedia' => 'nullable|boolean',
            'varian' => 'required|array|min:1',
            'varian.*.ukuran' => 'required|string',
            'varian.*.warna' => 'required|string',
            'varian.*.stok' => 'required|integer|min:0',
        ], [
            'nama.required' => 'Nama produk wajib diisi.',
            'harga.required' => 'Harga produk wajib diisi.',
            'harga.integer' => 'Harga harus berupa angka bulat positif.',
            'kategori.required' => 'Kategori produk wajib diisi.',
            'bahan.required' => 'Bahan pakaian/aksesori wajib diisi.',
            'merek.required' => 'Merek produk wajib diisi.',
            'varian.required' => 'Minimal satu varian produk wajib disertakan.',
            'varian.*.ukuran.required' => 'Ukuran varian wajib diisi.',
            'varian.*.warna.required' => 'Warna varian wajib diisi.',
            'varian.*.stok.required' => 'Stok varian wajib diisi.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi formulir gagal.', 422, $validator->errors());
        }

        // Cari atau buat kategori
        $kategori = Kategori::firstOrCreate([
            'nama' => trim($request->input('kategori')),
        ]);

        return DB::transaction(function () use ($request, $kategori) {
            $produk = Produk::create([
                'kategori_id' => $kategori->id,
                'nama' => $request->input('nama'),
                'harga' => (int) $request->input('harga'),
                'harga_coret' => $request->filled('harga_coret') ? (int) $request->input('harga_coret') : null,
                'label' => $request->input('label'),
                'tersedia' => $request->boolean('tersedia', true),
                'deskripsi' => $request->input('deskripsi'),
                'bahan' => $request->input('bahan'),
                'merek' => $request->input('merek'),
                'gambar' => $request->input('gambar'),
            ]);

            foreach ($request->input('varian') as $v) {
                VarianProduk::create([
                    'produk_id' => $produk->id,
                    'ukuran' => $v['ukuran'],
                    'warna' => $v['warna'],
                    'stok' => (int) $v['stok'],
                ]);
            }

            $produk->load(['kategori', 'varian']);

            return $this->sukses($produk->formatRincian(), 'Produk berhasil ditambahkan', 201);
        });
    }

    /**
     * PUT /api/produk/{id} — Ubah produk dan perbarui varian
     */
    #[OA\Put(
        path: '/produk/{id}',
        summary: 'Ubah data produk dan varian (khusus admin)',
        tags: ['Katalog'],
        security: [['adminKey' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                properties: [
                    new OA\Property(property: 'nama', type: 'string', example: 'Kemeja Linen Atelier'),
                    new OA\Property(property: 'harga', type: 'integer', example: 350000),
                    new OA\Property(property: 'harga_coret', type: 'integer', nullable: true),
                    new OA\Property(property: 'kategori', type: 'string', example: 'Atasan'),
                    new OA\Property(property: 'bahan', type: 'string', example: '100% Linen'),
                    new OA\Property(property: 'merek', type: 'string', example: 'ME Atelier'),
                    new OA\Property(property: 'deskripsi', type: 'string', nullable: true),
                    new OA\Property(property: 'tersedia', type: 'boolean', example: true),
                    new OA\Property(property: 'varian', type: 'array', items: new OA\Items(type: 'object')),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Produk berhasil diubah'),
            new OA\Response(response: 401, description: 'X-Admin-Key tidak valid'),
            new OA\Response(response: 404, description: 'Produk tidak ditemukan'),
            new OA\Response(response: 409, description: 'Varian terpakai di pesanan aktif'),
            new OA\Response(response: 422, description: 'Validasi pembaruan gagal'),
        ]
    )]
    public function update(Request $request, int $id): JsonResponse
    {
        $produk = Produk::with('varian')->find($id);

        if (! $produk) {
            return $this->gagal('Produk tidak ditemukan.', 404);
        }

        $validator = Validator::make($request->all(), [
            'nama' => 'sometimes|required|string|max:255',
            'harga' => 'sometimes|required|integer|min:1',
            'harga_coret' => 'nullable|integer|gt:harga',
            'label' => 'nullable|array|max:2',
            'label.*' => 'string|distinct|in:eksklusif,populer,flash_sale',
            'kategori' => 'sometimes|required|string',
            'bahan' => 'sometimes|required|string|max:255',
            'merek' => 'sometimes|required|string|max:255',
            'deskripsi' => 'nullable|string',
            'tersedia' => 'nullable|boolean',
            'varian' => 'nullable|array',
            'varian.*.ukuran' => 'required_with:varian|string',
            'varian.*.warna' => 'required_with:varian|string',
            'varian.*.stok' => 'required_with:varian|integer|min:0',
        ], [
            'nama.required' => 'Nama produk tidak boleh kosong.',
            'harga.integer' => 'Harga harus berupa angka bulat positif.',
            'varian.*.stok.min' => 'Stok varian tidak boleh bernilai negatif.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi pembaruan gagal.', 422, $validator->errors());
        }

        return DB::transaction(function () use ($request, $produk) {
            if ($request->filled('kategori')) {
                $kategori = Kategori::firstOrCreate(['nama' => trim($request->input('kategori'))]);
                $produk->kategori_id = $kategori->id;
            }

            if ($request->has('nama')) {
                $produk->nama = $request->input('nama');
            }
            if ($request->has('harga_coret')) {
                $produk->harga_coret = $request->filled('harga_coret') ? (int) $request->input('harga_coret') : null;
            }
            if ($request->has('label')) {
                $produk->label = $request->input('label');
            }
            if ($request->has('harga')) {
                $produk->harga = (int) $request->input('harga');
            }
            if ($request->has('tersedia')) {
                $produk->tersedia = $request->boolean('tersedia');
            }
            if ($request->has('deskripsi')) {
                $produk->deskripsi = $request->input('deskripsi');
            }
            if ($request->has('bahan')) {
                $produk->bahan = $request->input('bahan');
            }
            if ($request->has('merek')) {
                $produk->merek = $request->input('merek');
            }
            if ($request->has('gambar')) {
                $produk->gambar = $request->input('gambar');
            }
            $produk->save();

            // Pembaruan varian jika dikirim
            if ($request->has('varian') && is_array($request->input('varian'))) {
                $idVarianTersedia = [];

                foreach ($request->input('varian') as $v) {
                    if (isset($v['id']) && $v['id']) {
                        $varianLama = VarianProduk::where('produk_id', $produk->id)->find($v['id']);
                        if ($varianLama) {
                            $varianLama->update([
                                'ukuran' => $v['ukuran'],
                                'warna' => $v['warna'],
                                'stok' => (int) $v['stok'],
                            ]);
                            $idVarianTersedia[] = $varianLama->id;

                            continue;
                        }
                    }

                    // Varian baru
                    $varianBaru = VarianProduk::create([
                        'produk_id' => $produk->id,
                        'ukuran' => $v['ukuran'],
                        'warna' => $v['warna'],
                        'stok' => (int) $v['stok'],
                    ]);
                    $idVarianTersedia[] = $varianBaru->id;
                }

                // Hapus varian yang dihilangkan. Dihapus satu per satu (bukan query massal) agar
                // event model jalan: varian di pesanan aktif melempar ProdukTerpakaiException
                // -> transaksi dibatalkan dan klien menerima 409.
                if (! empty($idVarianTersedia)) {
                    VarianProduk::where('produk_id', $produk->id)
                        ->whereNotIn('id', $idVarianTersedia)
                        ->get()
                        ->each->delete();
                }
            }

            $produk->load(['kategori', 'varian']);

            return $this->sukses($produk->formatRincian(), 'Produk berhasil diubah', 200);
        });
    }

    /**
     * DELETE /api/produk/{id} — Hapus produk (409 bila terpakai pada pesanan aktif)
     */
    #[OA\Delete(
        path: '/produk/{id}',
        summary: 'Hapus produk (khusus admin)',
        tags: ['Katalog'],
        security: [['adminKey' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Produk berhasil dihapus'),
            new OA\Response(response: 401, description: 'X-Admin-Key tidak valid'),
            new OA\Response(response: 404, description: 'Produk tidak ditemukan'),
            new OA\Response(response: 409, description: 'Produk masih terpakai pada pesanan aktif'),
        ]
    )]
    public function destroy(int $id): JsonResponse
    {
        $produk = Produk::find($id);

        if (! $produk) {
            return $this->gagal('Produk tidak ditemukan.', 404);
        }

        // Produk di pesanan aktif ditolak 409 oleh event model (ProdukTerpakaiException).
        // Produk di pesanan selesai/dibatalkan boleh dihapus: detail_pesanan menyimpan salinan
        // nama, ukuran, warna, dan harga, dan rujukannya dikosongkan (nullOnDelete).
        $produk->delete();

        return $this->sukses(null, 'Produk berhasil dihapus', 200);
    }
}
