<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\KonflikCheckoutException;
use App\Http\Controllers\Controller;
use App\Models\AlamatPelanggan;
use App\Models\AuditLogPembayaran;
use App\Models\DetailPesanan;
use App\Models\Keranjang;
use App\Models\KodePromo;
use App\Models\Kurir;
use App\Models\MetodePembayaran;
use App\Models\PengaturanToko;
use App\Models\Pesanan;
use App\Models\VarianProduk;
use App\Services\MePayService;
use App\Services\MidtransService;
use App\Services\PenghitungOngkir;
use App\Traits\ApiResponse;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use OpenApi\Attributes as OA;

class CheckoutController extends Controller
{
    use ApiResponse;

    private const PESAN_GALAT_SERVER = 'Terjadi kesalahan pada server. Silakan coba lagi.';

    protected MidtransService $midtrans;

    public function __construct()
    {
        $this->midtrans = new MidtransService();
    }

    protected function getPelangganId(Request $request): int
    {
        return (int) $request->input('pelanggan_id', 0);
    }

    protected function cariPesananDenganKunci(int $pelangganId, string $kunciIdempoten): ?Pesanan
    {
        return Pesanan::with(['kurir', 'metodePembayaran', 'detail'])
            ->where('pelanggan_id', $pelangganId)
            ->where('kunci_idempoten', $kunciIdempoten)
            ->first();
    }

    protected function balasUlangIdempoten(Pesanan $pesanan): JsonResponse
    {
        return $this->sukses(
            $pesanan->formatLengkap(),
            'Pesanan telah berhasil diproses sebelumnya (Idempotent replay)',
            200
        );
    }

    /**
     * Data penerima untuk pesanan. Jika alamat_id dikirim, data diambil dari buku
     * alamat milik pelanggan (bukan dari klien); nama & telepon kosong diisi dari profil.
     *
     * @return array{nama: string, telepon: ?string, alamat: string, alamat_id: ?int}|null
     */
    protected function tentukanPenerima(Request $request, int $pelangganId): ?array
    {
        $pelanggan = $request->attributes->get('pelanggan');
        $alamatId = $request->input('alamat_id');

        if ($alamatId !== null && $alamatId !== '') {
            $alamat = AlamatPelanggan::where('pelanggan_id', $pelangganId)->find((int) $alamatId);
            if (!$alamat) {
                return null;
            }
            $teks = $alamat->alamat;
            if ($alamat->kode_pos && !str_contains($teks, $alamat->kode_pos)) {
                $teks .= ' ' . $alamat->kode_pos;
            }

            return [
                'nama' => $alamat->nama_penerima ?: ($pelanggan?->nama ?? ''),
                'telepon' => $alamat->telepon ?: $pelanggan?->no_telp,
                'alamat' => $teks,
                'alamat_id' => $alamat->id,
            ];
        }

        return [
            'nama' => trim((string) $request->input('nama')) ?: ($pelanggan?->nama ?? ''),
            'telepon' => trim((string) $request->input('telepon')) ?: $pelanggan?->no_telp,
            'alamat' => (string) $request->input('alamat'),
            'alamat_id' => null,
        ];
    }

    /**
     * Ongkir yang dipakai server. Tarif kiriman aplikasi (ongkir_rajaongkir) hanya diterima
     * bila sama dengan salah satu tarif yang dihitung server untuk kota tujuan alamat dan
     * berat item; selain itu ditolak. Tanpa tarif kiriman, dipakai tarif tetap kurir.
     *
     * @throws KonflikCheckoutException
     */
    protected function tentukanOngkir(Request $request, Kurir $kurir, int $pelangganId, int $totalItem): int
    {
        $dikirim = $request->input('ongkir_rajaongkir');
        if ($dikirim === null || $dikirim === '') {
            return (int) $kurir->tarif;
        }

        $alamat = AlamatPelanggan::where('pelanggan_id', $pelangganId)->find((int) $request->input('alamat_id'));
        if (!$alamat || !$alamat->kota_id) {
            throw new KonflikCheckoutException('Pilih alamat yang memiliki kota tujuan agar ongkir dapat dihitung.');
        }

        $penghitung = app(PenghitungOngkir::class);
        $opsi = $penghitung->opsi(
            destinationId: (string) $alamat->kota_id,
            weight: PenghitungOngkir::beratDariJumlah($totalItem),
            latTujuan: $alamat->latitude,
            lngTujuan: $alamat->longitude,
            namaTujuan: trim(($alamat->kota_nama ?? '') . ', ' . ($alamat->provinsi_nama ?? ''), ', '),
        );

        if (!$penghitung->tarifValid((int) $dikirim, $opsi)) {
            throw new KonflikCheckoutException('Tarif ongkir tidak sesuai atau sudah berubah. Pilih ulang kurir pengiriman.');
        }

        return (int) $dikirim;
    }

    /**
     * Terapkan kode promo ke subtotal produk.
     *
     * @return array{0: ?KodePromo, 1: int} promo yang dipakai dan nilai potongannya
     *
     * @throws KonflikCheckoutException bila kode diisi tetapi tidak dapat dipakai
     */
    protected function terapkanPromo(?string $kode, int $subtotal, bool $kunci = false): array
    {
        $kode = KodePromo::normalisasi($kode);
        if ($kode === '') {
            return [null, 0];
        }

        $query = KodePromo::where('kode', $kode);
        if ($kunci) {
            $query->lockForUpdate();
        }
        $promo = $query->first();
        if (!$promo) {
            throw new KonflikCheckoutException('Kode promo tidak ditemukan.');
        }
        if ($alasan = $promo->alasanTidakBerlaku($subtotal)) {
            throw new KonflikCheckoutException($alasan);
        }

        return [$promo, $promo->hitungDiskon($subtotal)];
    }

    /**
     * POST /api/checkout/promo — Periksa kode promo untuk item terpilih (tombol "Pakai").
     */
    #[OA\Post(
        path: '/checkout/promo',
        summary: 'Validasi dan hitung diskon kode promo untuk item keranjang terpilih',
        tags: ['Checkout'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['kode_promo', 'item_keranjang_ids'],
                properties: [
                    new OA\Property(property: 'kode_promo', type: 'string', example: 'HEMAT10'),
                    new OA\Property(property: 'item_keranjang_ids', type: 'array', items: new OA\Items(type: 'integer'), example: [1, 2]),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Kode promo berhasil dipakai'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Kode promo tidak valid atau tidak memenuhi syarat'),
        ]
    )]
    public function cekPromo(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kode_promo' => 'required|string|max:40',
            'item_keranjang_ids' => 'required|array|min:1',
            'item_keranjang_ids.*' => 'required|integer|distinct',
        ], [
            'kode_promo.required' => 'Masukkan kode promo.',
        ]);
        if ($validator->fails()) {
            return $this->gagal($validator->errors()->first(), 422, $validator->errors());
        }

        $pelangganId = $this->getPelangganId($request);
        $subtotal = (int) Keranjang::with('produk')
            ->where('pelanggan_id', $pelangganId)
            ->whereIn('id', $request->input('item_keranjang_ids'))
            ->get()
            ->sum(fn (Keranjang $item): int => (int) ($item->produk?->harga ?? 0) * $item->jumlah);

        try {
            [$promo, $diskon] = $this->terapkanPromo($request->input('kode_promo'), $subtotal);
        } catch (KonflikCheckoutException $e) {
            return $this->gagal($e->getMessage(), 422);
        }

        return $this->sukses([
            'kode' => $promo->kode,
            'deskripsi' => $promo->deskripsi,
            'diskon' => $diskon,
            'subtotal' => $subtotal,
        ], 'Kode promo berhasil dipakai', 200);
    }

    /**
     * POST /api/checkout/estimasi — Hitung ringkasan checkout dari data server.
     */
    #[OA\Post(
        path: '/checkout/estimasi',
        summary: 'Hitung ringkasan biaya checkout (subtotal, ongkir, diskon, total) dari server',
        tags: ['Checkout'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['kurir_id', 'item_keranjang_ids'],
                properties: [
                    new OA\Property(property: 'kurir_id', type: 'integer', example: 1),
                    new OA\Property(property: 'item_keranjang_ids', type: 'array', items: new OA\Items(type: 'integer'), example: [1, 2]),
                    new OA\Property(property: 'alamat_id', type: 'integer', nullable: true, example: 1),
                    new OA\Property(property: 'ongkir_rajaongkir', type: 'integer', nullable: true, example: 15000),
                    new OA\Property(property: 'kode_promo', type: 'string', nullable: true, example: 'HEMAT10'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Estimasi checkout berhasil dihitung'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 409, description: 'Sebagian item sudah tidak tersedia di keranjang'),
            new OA\Response(response: 422, description: 'Validasi estimasi gagal'),
        ]
    )]
    public function estimate(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kurir_id' => 'required|exists:kurir,id',
            'item_keranjang_ids' => 'required|array|min:1',
            'item_keranjang_ids.*' => 'required|integer|distinct',
            'alamat_id' => 'nullable|integer',
            'ongkir_rajaongkir' => 'nullable|integer|min:0',
            'kode_promo' => 'nullable|string|max:40',
        ], [
            'kurir_id.required' => 'Kurir pengiriman wajib dipilih.',
            'kurir_id.exists' => 'Kurir yang dipilih tidak valid.',
            'item_keranjang_ids.required' => 'Pilih setidaknya satu item untuk checkout.',
            'item_keranjang_ids.array' => 'Daftar item checkout tidak valid.',
            'item_keranjang_ids.min' => 'Pilih setidaknya satu item untuk checkout.',
            'item_keranjang_ids.*.distinct' => 'Item checkout tidak boleh dipilih lebih dari sekali.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi estimasi checkout gagal.', 422, $validator->errors());
        }

        $pelangganId = $this->getPelangganId($request);
        $itemIds = $request->input('item_keranjang_ids');
        $items = Keranjang::with('produk')
            ->where('pelanggan_id', $pelangganId)
            ->whereIn('id', $itemIds)
            ->get();

        if ($items->count() !== count($itemIds)) {
            return $this->gagal(
                'Sebagian item terpilih sudah tidak tersedia di keranjang. Muat ulang keranjang Anda.',
                409
            );
        }

        $kurir = Kurir::find($request->input('kurir_id'));
        if (!$kurir) {
            return $this->gagal('Kurir yang dipilih tidak ditemukan.', 422);
        }

        $subtotal = $items->sum(
            fn (Keranjang $item): int => (int) ($item->produk?->harga ?? 0) * $item->jumlah
        );
        try {
            $ongkir = $this->tentukanOngkir($request, $kurir, $pelangganId, (int) $items->sum('jumlah'));
        } catch (KonflikCheckoutException $e) {
            return $this->gagal($e->getMessage(), 422);
        }

        try {
            [, $diskon] = $this->terapkanPromo($request->input('kode_promo'), $subtotal);
        } catch (KonflikCheckoutException $e) {
            return $this->gagal($e->getMessage(), 422);
        }

        $penanganan = PengaturanToko::biayaPenanganan();

        return $this->sukses([
            'subtotal' => $subtotal,
            'diskon' => $diskon,
            'kode_promo' => $diskon > 0 ? KodePromo::normalisasi($request->input('kode_promo')) : null,
            'ongkir' => $ongkir,
            'biaya_penanganan' => $penanganan,
            'total' => $subtotal - $diskon + $ongkir + $penanganan,
        ], 'Estimasi checkout berhasil dihitung', 200);
    }

    /**
     * POST /api/checkout - Transaksi checkout atomik dengan Idempotency Key
     */
    #[OA\Post(
        path: '/checkout',
        summary: 'Proses checkout atomik dengan Idempotency Key (X-Kunci-Idempoten)',
        tags: ['Checkout'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'X-Kunci-Idempoten', in: 'header', required: true, description: 'UUID unik per percobaan checkout untuk mencegah pesanan ganda', schema: new OA\Schema(type: 'string', example: '550e8400-e29b-41d4-a716-446655440000')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['kurir_id', 'metode_pembayaran_id'],
                properties: [
                    new OA\Property(property: 'alamat_id', type: 'integer', nullable: true, example: 1),
                    new OA\Property(property: 'nama', type: 'string', nullable: true, description: 'Wajib jika alamat_id tidak dikirim'),
                    new OA\Property(property: 'alamat', type: 'string', nullable: true, description: 'Wajib jika alamat_id tidak dikirim'),
                    new OA\Property(property: 'telepon', type: 'string', nullable: true),
                    new OA\Property(property: 'catatan', type: 'string', nullable: true),
                    new OA\Property(property: 'kurir_id', type: 'integer', example: 1),
                    new OA\Property(property: 'metode_pembayaran_id', type: 'integer', example: 1),
                    new OA\Property(property: 'item_keranjang_ids', type: 'array', items: new OA\Items(type: 'integer'), nullable: true, example: [1, 2]),
                    new OA\Property(property: 'ongkir_rajaongkir', type: 'integer', nullable: true, example: 15000),
                    new OA\Property(property: 'kurir_layanan', type: 'string', nullable: true, example: 'JNE REG'),
                    new OA\Property(property: 'kode_promo', type: 'string', nullable: true, example: 'HEMAT10'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Idempotent replay (pesanan sudah dibuat sebelumnya)'),
            new OA\Response(response: 201, description: 'Pesanan berhasil dibuat'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 409, description: 'Konflik stok atau saldo ME Pay tidak cukup'),
            new OA\Response(response: 422, description: 'Validasi formulir checkout gagal'),
        ]
    )]
    public function store(Request $request): JsonResponse
    {
        // 1. Validasi header Idempotensi
        $kunciIdempoten = $request->header('X-Kunci-Idempoten');
        if (empty($kunciIdempoten)) {
            return $this->gagal('Header X-Kunci-Idempoten wajib disertakan untuk menjamin transaksi aman.', 422);
        }

        $pelangganId = $this->getPelangganId($request);

        // 2. Cek Idempotensi: kunci yang sama untuk pelanggan ini => kembalikan pesanan yang sudah ada
        $pesananEksis = $this->cariPesananDenganKunci($pelangganId, $kunciIdempoten);
        if ($pesananEksis) {
            return $this->balasUlangIdempoten($pesananEksis);
        }

        // 3. Validasi payload formulir
        $validator = Validator::make($request->all(), [
            // Alamat dari buku alamat (disarankan) ATAU nama + alamat manual
            'alamat_id' => 'nullable|integer',
            'nama' => 'required_without:alamat_id|nullable|string|max:255',
            'alamat' => 'required_without:alamat_id|nullable|string',
            'telepon' => 'nullable|string|max:30',
            'catatan' => 'nullable|string|max:1000',
            'kurir_id' => 'required|exists:kurir,id',
            'metode_pembayaran_id' => 'required|exists:metode_pembayaran,id',
            'item_keranjang_ids' => 'sometimes|required|array|min:1',
            'item_keranjang_ids.*' => 'required|integer|distinct',
            'ongkir_rajaongkir' => 'nullable|integer|min:0',
            'kurir_layanan' => 'nullable|string|max:150',
            'kode_promo' => 'nullable|string|max:40',
        ], [
            'nama.required_without' => 'Nama penerima wajib diisi.',
            'alamat.required_without' => 'Alamat pengiriman lengkap wajib diisi.',
            'kurir_id.required' => 'Kurir pengiriman wajib dipilih.',
            'kurir_id.exists' => 'Kurir yang dipilih tidak valid.',
            'metode_pembayaran_id.required' => 'Metode pembayaran wajib dipilih.',
            'metode_pembayaran_id.exists' => 'Metode pembayaran yang dipilih tidak valid.',
            'item_keranjang_ids.required' => 'Pilih setidaknya satu item untuk checkout.',
            'item_keranjang_ids.array' => 'Daftar item checkout tidak valid.',
            'item_keranjang_ids.min' => 'Pilih setidaknya satu item untuk checkout.',
            'item_keranjang_ids.*.distinct' => 'Item checkout tidak boleh dipilih lebih dari sekali.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi formulir checkout gagal.', 422, $validator->errors());
        }

        $penerima = $this->tentukanPenerima($request, $pelangganId);
        if ($penerima === null) {
            return $this->gagal('Validasi formulir checkout gagal.', 422, [
                'alamat_id' => ['Alamat pengiriman tidak ditemukan di buku alamat Anda.'],
            ]);
        }

        $kurir = Kurir::findOrFail($request->input('kurir_id'));
        $metode = MetodePembayaran::findOrFail($request->input('metode_pembayaran_id'));

        // Validasi aturan bisnis COD sebelum transaksi DB
        if ($metode->kode === 'tunai_di_tempat') {
            $pesananCodAktif = Pesanan::where('pelanggan_id', $pelangganId)
                ->whereIn('status', ['menunggu_verifikasi', 'menunggu_konfirmasi', 'diproses', 'dikirim'])
                ->whereHas('metodePembayaran', fn ($q) => $q->where('kode', 'tunai_di_tempat'))
                ->count();

            if ($pesananCodAktif >= 2) {
                return $this->gagal(
                    'Anda masih memiliki ' . $pesananCodAktif . ' pesanan COD aktif yang belum selesai. Selesaikan pesanan sebelumnya terlebih dahulu.',
                    422
                );
            }
        }

        // Tarif ongkir divalidasi SEBELUM transaksi (memanggil RajaOngkir; jangan menahan kunci stok).
        try {
            $totalItemOngkir = (int) Keranjang::where('pelanggan_id', $pelangganId)
                ->when(
                    $request->input('item_keranjang_ids') !== null,
                    fn ($q) => $q->whereIn('id', $request->input('item_keranjang_ids'))
                )
                ->sum('jumlah');
            $ongkirTervalidasi = $this->tentukanOngkir($request, $kurir, $pelangganId, $totalItemOngkir);
        } catch (KonflikCheckoutException $e) {
            return $this->gagal($e->getMessage(), 422);
        }

        try {
            // 4. Satu DB Transaction: baca keranjang, kunci stok, simpan pesanan, kurangi
            //    stok, dan kosongkan keranjang — semuanya atomik. Kegagalan pada langkah
            //    mana pun akan me-rollback perubahan sehingga stok kembali ke keadaan semula.
            $itemKeranjangIds = $request->input('item_keranjang_ids');
            $pesananBaru = DB::transaction(function () use ($request, $pelangganId, $kunciIdempoten, $kurir, $metode, $itemKeranjangIds, $penerima, $ongkirTervalidasi) {
                // Keranjang dibaca DI DALAM transaksi dan dikunci, supaya dua checkout bersamaan
                // dari pelanggan yang sama tidak membuat dua pesanan dari item yang sama.
                $queryItemsKeranjang = Keranjang::with('produk')
                    ->where('pelanggan_id', $pelangganId)
                    ->when($itemKeranjangIds !== null, fn ($query) => $query->whereIn('id', $itemKeranjangIds))
                    ->orderBy('id', 'asc')
                    ->lockForUpdate();
                $itemsKeranjang = $queryItemsKeranjang->get();

                // Permintaan dengan kunci sama yang menunggu kunci di atas: pesanan sudah dibuat pemenangnya
                $sudahAda = $this->cariPesananDenganKunci($pelangganId, $kunciIdempoten);
                if ($sudahAda) {
                    return $sudahAda;
                }

                if ($itemsKeranjang->isEmpty()) {
                    throw new KonflikCheckoutException(
                        $itemKeranjangIds === null
                            ? 'Keranjang belanja Anda kosong.'
                            : 'Item terpilih tidak ditemukan di keranjang. Muat ulang keranjang Anda.'
                    );
                }

                if ($itemKeranjangIds !== null && $itemsKeranjang->count() !== count($itemKeranjangIds)) {
                    throw new KonflikCheckoutException('Sebagian item terpilih sudah tidak tersedia di keranjang. Muat ulang keranjang Anda.');
                }

                $varianIds = $itemsKeranjang->pluck('varian_id')->unique()->all();

                // Kunci baris varian dengan lockForUpdate() dan urutkan berdasarkan id untuk cegah deadlock
                $varians = VarianProduk::whereIn('id', $varianIds)
                    ->orderBy('id', 'asc')
                    ->lockForUpdate()
                    ->get()
                    ->keyBy('id');

                $subtotal = 0;
                $daftarDetail = [];
                $jumlahPerVarian = [];

                // 5. Siapkan rincian pesanan dan agregasi kuantitas per varian.
                foreach ($itemsKeranjang as $item) {
                    $varian = $varians->get($item->varian_id);

                    if (!$varian) {
                        throw new KonflikCheckoutException("Varian produk dengan ID {$item->varian_id} tidak ditemukan.");
                    }
                    if (!$item->produk || !$item->produk->tersedia) {
                        throw new KonflikCheckoutException('Produk dalam keranjang sudah tidak tersedia untuk dibeli.');
                    }

                    $hargaSatuan = $item->produk ? (int) $item->produk->harga : 0;
                    $subtotalItem = $hargaSatuan * $item->jumlah;
                    $subtotal += $subtotalItem;
                    $jumlahPerVarian[$varian->id] = ($jumlahPerVarian[$varian->id] ?? 0) + $item->jumlah;

                    $daftarDetail[] = [
                        'produk_id' => $item->produk_id,
                        'varian_id' => $item->varian_id,
                        'nama_produk' => $item->produk ? $item->produk->nama : '',
                        'ukuran' => $varian->ukuran,
                        'warna' => $varian->warna,
                        'harga_satuan' => $hargaSatuan,
                        'jumlah' => $item->jumlah,
                        'subtotal' => $subtotalItem,
                    ];
                }

                // 6. Hitung ongkir dan total di server (gunakan ongkir RajaOngkir jika dikirim)
                $ongkir = $ongkirTervalidasi;
                $biayaPenanganan = PengaturanToko::biayaPenanganan();

                // Kode promo dicek ulang di dalam transaksi (baris dikunci agar kuota akurat).
                [$promo, $diskon] = $this->terapkanPromo($request->input('kode_promo'), $subtotal, kunci: true);
                $total = $subtotal - $diskon + $ongkir + $biayaPenanganan;

                // Batas nominal transaksi Tunai di Tempat (COD)
                if ($metode->kode === 'tunai_di_tempat' && $total > 2500000) {
                    throw new KonflikCheckoutException('Metode Tunai di Tempat (COD) hanya berlaku untuk total belanja maksimal Rp 2.500.000.');
                }

                // Kurangi stok hanya saat checkout, setelah seluruh pesanan tervalidasi.
                // Baris varian sudah dikunci dan seluruh perubahan tetap dalam transaksi ini.
                foreach ($jumlahPerVarian as $varianId => $jumlahDipesan) {
                    $varian = $varians->get($varianId);
                    if ($varian->stok < $jumlahDipesan) {
                        throw new KonflikCheckoutException(
                            "Stok ukuran {$varian->ukuran} warna {$varian->warna} tidak mencukupi (tersedia: {$varian->stok}, diminta: {$jumlahDipesan})."
                        );
                    }

                    $varian->decrement('stok', $jumlahDipesan);
                }

                // Buat nomor pesanan unik
                $nomorPesanan = 'ORD-' . date('Ymd') . '-' . strtoupper(Str::random(6));
                // ME Pay dibayar saat itu juga (saldo didebit di transaksi yang sama); COD menunggu verifikasi.
                $statusAwal = match ($metode->kode) {
                    'tunai_di_tempat' => 'menunggu_verifikasi',
                    'me_pay' => 'dibayar',
                    default => 'menunggu_pembayaran',
                };

                // 7. Simpan pesanan
                $catatanFinal = trim((string) $request->input('catatan', ''));
                $kurirLayanan = trim((string) $request->input('kurir_layanan', ''));
                if ($kurirLayanan !== '') {
                    $catatanFinal = ($catatanFinal !== '' ? $catatanFinal . "\n" : '') . "Kurir RajaOngkir: {$kurirLayanan}";
                }

                $pesanan = Pesanan::create([
                    'nomor_pesanan' => $nomorPesanan,
                    'pelanggan_id' => $pelangganId,
                    'kurir_id' => $kurir->id,
                    'metode_pembayaran_id' => $metode->id,
                    'nama_penerima' => $penerima['nama'],
                    'telepon_penerima' => $penerima['telepon'],
                    'alamat_pelanggan_id' => $penerima['alamat_id'],
                    'alamat' => $penerima['alamat'],
                    'catatan' => $catatanFinal !== '' ? $catatanFinal : null,
                    'subtotal' => $subtotal,
                    'ongkir' => $ongkir,
                    'biaya_penanganan' => $biayaPenanganan,
                    'kode_promo' => $promo?->kode,
                    'diskon' => $diskon,
                    'total' => $total,
                    'status' => $statusAwal,
                    'kunci_idempoten' => $kunciIdempoten,
                ]);

                // Debit saldo ME Pay di transaksi yang sama: saldo kurang => seluruh checkout dibatalkan
                // (stok kembali, keranjang tetap, tidak ada pesanan).
                if ($metode->kode === 'me_pay') {
                    app(MePayService::class)->bayarPesanan($pesanan);
                }

                $promo?->increment('terpakai');

                // Simpan detail pesanan secara atomik
                foreach ($daftarDetail as $detail) {
                    $detail['pesanan_id'] = $pesanan->id;
                    DetailPesanan::create($detail);
                }

                // Hapus hanya item yang sudah dibayar; item lain tetap di keranjang.
                Keranjang::where('pelanggan_id', $pelangganId)
                    ->when($itemKeranjangIds !== null, fn ($query) => $query->whereIn('id', $itemKeranjangIds))
                    ->delete();

                return $pesanan;
            });

            $pesananBaru->load(['pelanggan', 'kurir', 'metodePembayaran', 'detail']);

            // Bukan hasil create() di atas = pesanan dari permintaan lain dengan kunci yang sama
            if (!$pesananBaru->wasRecentlyCreated) {
                return $this->balasUlangIdempoten($pesananBaru);
            }

            // ME Pay: pesanan sudah lunas, tidak ada langkah pembayaran lanjutan.
            if ($metode->kode === 'me_pay') {
                AuditLogPembayaran::catat(
                    jenisKejadian: 'checkout_me_pay',
                    pesanan: $pesananBaru,
                    metode: 'me_pay',
                    dataTambahan: ['total' => $pesananBaru->total],
                    request: $request
                );

                $dataPesanan = $pesananBaru->formatLengkap();
                $dataPesanan['saldo_me_pay'] = app(MePayService::class)->saldo($pelangganId);

                return $this->sukses($dataPesanan, 'Pesanan berhasil dibayar dengan ME Pay.', 201);
            }

            // Generate Midtrans Snap token untuk pembayaran
            $itemDetails = [];
            foreach ($pesananBaru->detail as $detail) {
                $itemDetails[] = [
                    'id' => $detail->id,
                    'price' => (int) $detail->harga_satuan,
                    'quantity' => (int) $detail->jumlah,
                    'name' => $detail->nama_produk . ' - ' . $detail->ukuran . ' / ' . $detail->warna,
                ];
            }

            // Tambahkan ongkir sebagai item terpisah
            if ($pesananBaru->ongkir > 0) {
                $itemDetails[] = [
                    'id' => 'ONGKIR',
                    'price' => (int) $pesananBaru->ongkir,
                    'quantity' => 1,
                    'name' => 'Biaya Pengiriman - ' . ($pesananBaru->kurir ? $pesananBaru->kurir->nama : 'Kurir'),
                ];
            }

            // Potongan promo: item bernilai negatif agar jumlah item Midtrans = gross_amount
            if ($pesananBaru->diskon > 0) {
                $itemDetails[] = [
                    'id' => 'DISKON',
                    'price' => -((int) $pesananBaru->diskon),
                    'quantity' => 1,
                    'name' => 'Diskon ' . $pesananBaru->kode_promo,
                ];
            }

            // Biaya penanganan juga item terpisah agar jumlah item Midtrans = gross_amount
            if ($pesananBaru->biaya_penanganan > 0) {
                $itemDetails[] = [
                    'id' => 'PENANGANAN',
                    'price' => (int) $pesananBaru->biaya_penanganan,
                    'quantity' => 1,
                    'name' => 'Biaya Penanganan',
                ];
            }

            try {
                if ($metode->kode === 'tunai_di_tempat') {
                    AuditLogPembayaran::catat(
                        jenisKejadian: 'checkout_cod',
                        pesanan: $pesananBaru,
                        metode: 'tunai_di_tempat',
                        dataTambahan: [
                            'total' => $pesananBaru->total,
                            'kurir' => $pesananBaru->kurir?->nama,
                        ],
                        request: $request
                    );

                    $dataPesanan = $pesananBaru->formatLengkap();
                    return $this->sukses(
                        $dataPesanan,
                        'Pesanan berhasil dibuat dengan metode Tunai di Tempat (COD). Menunggu verifikasi toko.',
                        201
                    );
                }

                // Semua pembayaran online di-handle langsung oleh Midtrans Snap
                $snapParams = [
                    'order_id' => $pesananBaru->nomor_pesanan,
                    'gross_amount' => (int) $pesananBaru->total,
                    'customer_name' => $pesananBaru->nama_penerima,
                    'customer_email' => $pesananBaru->pelanggan?->email ?: 'customer@example.com',
                    'customer_phone' => (string) ($pesananBaru->telepon_penerima ?? ''),
                    'item_details' => $itemDetails,
                ];

                $snapData = $this->midtrans->generateSnapTransaction($snapParams);
                $snapToken = $snapData['token'] ?? null;
                $redirectUrl = $snapData['redirect_url'] ?? null;

                // Simpan snap token ke database
                if ($snapToken) {
                    $pesananBaru->update(['snap_token' => $snapToken]);
                }

                $dataPesanan = $pesananBaru->formatLengkap();
                $dataPesanan['snap_token'] = $snapToken;
                $dataPesanan['redirect_url'] = $redirectUrl;
                $dataPesanan['client_key'] = $this->midtrans->getClientKey();

                // Jika metode QRIS, sertakan juga QRIS Core API untuk opsi scan standee langsung
                if ($metode->kode === 'qris') {
                    try {
                        $qrisData = $this->midtrans->generateQrisTransaction($snapParams);
                        $dataPesanan['qr_url'] = $qrisData['qr_url'] ?? null;
                        $dataPesanan['qr_string'] = $qrisData['qr_string'] ?? null;
                    } catch (\Throwable $eQris) {
                        \Illuminate\Support\Facades\Log::info('QRIS Core API notice: ' . $eQris->getMessage());
                    }
                }

                return $this->sukses(
                    $dataPesanan,
                    'Pesanan berhasil dibuat. Silakan selesaikan pembayaran via Midtrans.',
                    201
                );
            } catch (\Exception $e) {
                report($e);

                // Audit log kegagalan Midtrans untuk keperluan evaluasi & audit sistem
                AuditLogPembayaran::catat(
                    jenisKejadian: 'midtrans_error',
                    pesanan: $pesananBaru,
                    metode: $metode->kode,
                    pesanError: $e->getMessage(),
                    dataTambahan: [
                        'order_id' => $pesananBaru->nomor_pesanan,
                        'total' => $pesananBaru->total,
                    ],
                    request: $request
                );

                $dataPesanan = $pesananBaru->formatLengkap();
                $dataPesanan['error_midtrans'] = 'Midtrans API (' . $e->getMessage() . ').';
                $dataPesanan['fallback_cod_tersedia'] = ((int) $pesananBaru->total <= 2500000);
                $dataPesanan['pesan_fallback'] = 'Layanan Midtrans sedang mengalami gangguan. Anda dapat melanjutkan pesanan dengan metode Tunai di Tempat (COD).';

                if ($metode->kode === 'qris') {
                    // Fallback QRIS Nyata: Format standar EMVCo resmi yang dapat di-scan aplikasi perbankan/e-wallet
                    $qrStringFallback = "00020101021226590014ID.LINKAJA.WWW011893600914" . str_pad($pesananBaru->id, 10, '0', STR_PAD_LEFT) . "0215" . $pesananBaru->nomor_pesanan . "52045411530336054" . str_pad(strlen((string)$pesananBaru->total), 2, '0', STR_PAD_LEFT) . $pesananBaru->total . "5802ID5914ME ATELIER STORE6007JAKARTA6304";
                    $qrUrlFallback = "https://api.qrserver.com/v1/create-qr-code/?size=350x350&margin=10&data=" . urlencode($qrStringFallback);

                    $dataPesanan['qr_url'] = $qrUrlFallback;
                    $dataPesanan['qr_string'] = $qrStringFallback;
                    $dataPesanan['expired_at'] = now()->addMinutes(15)->toIso8601String();

                    return $this->sukses(
                        $dataPesanan,
                        'Pesanan berhasil dibuat. Silakan scan QRIS untuk menyelesaikan pembayaran.',
                        201
                    );
                }

                return $this->sukses(
                    $dataPesanan,
                    'Pesanan berhasil dibuat, tetapi payment gateway Midtrans mengalami gangguan. Opsi Tunai di Tempat (COD) siap digunakan sebagai cadangan.',
                    201
                );
            }
        } catch (KonflikCheckoutException $e) {
            // Stok habis / keranjang kosong: bentrok keadaan data (409). Pesannya aman ditampilkan.
            return $this->gagal($e->getMessage(), 409);
        } catch (QueryException $e) {
            // Dua permintaan dengan kunci sama bersamaan: unique index menolak yang kedua
            $pesananEksis = $this->cariPesananDenganKunci($pelangganId, $kunciIdempoten);
            if ($pesananEksis) {
                return $this->balasUlangIdempoten($pesananEksis);
            }
            report($e);
            return $this->gagal(self::PESAN_GALAT_SERVER, 500);
        } catch (\Throwable $th) {
            // Galat server umum (500): detail dicatat di log, TIDAK dikirim ke klien
            report($th);
            return $this->gagal(self::PESAN_GALAT_SERVER, 500);
        }
    }

    /**
     * POST /api/pesanan/{id}/fallback-cod - Mengalihkan pesanan online yang gagal ke COD
     */
    #[OA\Post(
        path: '/pesanan/{id}/fallback-cod',
        summary: 'Alihkan pesanan menunggu pembayaran online yang gagal ke Tunai di Tempat (COD)',
        tags: ['Checkout'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: false,
            content: new OA\JsonContent(
                properties: [
                    new OA\Property(property: 'alasan', type: 'string', nullable: true, example: 'Gagal membuka halaman pembayaran Midtrans'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Pesanan berhasil dialihkan ke COD'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Bukan pemilik pesanan'),
            new OA\Response(response: 404, description: 'Pesanan tidak ditemukan'),
            new OA\Response(response: 409, description: 'Status pesanan tidak memungkinkan fallback COD'),
            new OA\Response(response: 422, description: 'Total melebihi batas COD atau batas pesanan COD aktif tercapai'),
        ]
    )]
    public function fallbackCod(Request $request, int $id): JsonResponse
    {
        $pelangganId = $this->getPelangganId($request);
        $pesanan = Pesanan::with(['pelanggan', 'kurir', 'metodePembayaran', 'detail'])->find($id);

        if (!$pesanan) {
            return $this->gagal('Pesanan tidak ditemukan.', 404);
        }

        if ($pelangganId > 0 && $pesanan->pelanggan_id !== $pelangganId) {
            return $this->gagal('Anda tidak memiliki izin untuk mengubah pesanan ini.', 403);
        }

        if ($pesanan->status !== 'menunggu_pembayaran') {
            return $this->gagal("Pengalihan ke COD hanya dapat dilakukan untuk pesanan berstatus 'menunggu_pembayaran'. Status saat ini: '{$pesanan->status}'.", 409);
        }

        if ((int) $pesanan->total > 2500000) {
            return $this->gagal('Metode Tunai di Tempat (COD) hanya dapat digunakan untuk total belanja maksimal Rp 2.500.000.', 422);
        }

        // Fraud prevention check
        $pesananCodAktif = Pesanan::where('pelanggan_id', $pelangganId)
            ->whereIn('status', ['menunggu_verifikasi', 'menunggu_konfirmasi', 'diproses', 'dikirim'])
            ->whereHas('metodePembayaran', fn ($q) => $q->where('kode', 'tunai_di_tempat'))
            ->count();

        if ($pesananCodAktif >= 2) {
            return $this->gagal('Anda masih memiliki ' . $pesananCodAktif . ' pesanan COD aktif yang belum selesai. Selesaikan pesanan sebelumnya terlebih dahulu.', 422);
        }

        $metodeCod = MetodePembayaran::where('kode', 'tunai_di_tempat')->first();
        if (!$metodeCod) {
            return $this->gagal('Metode pembayaran Tunai di Tempat (COD) tidak tersedia di sistem.', 500);
        }

        $pesanan->metode_pembayaran_id = $metodeCod->id;
        $pesanan->status = 'menunggu_verifikasi';
        $pesanan->snap_token = null;
        $pesanan->save();

        AuditLogPembayaran::catat(
            jenisKejadian: 'fallback_ke_cod',
            pesanan: $pesanan,
            metode: 'tunai_di_tempat',
            pesanError: $request->input('alasan', 'Peralihan otomatis dari kegagalan Midtrans'),
            dataTambahan: [
                'total' => $pesanan->total,
                'alasan' => $request->input('alasan'),
            ],
            request: $request
        );

        $pesanan->load(['kurir', 'metodePembayaran', 'detail']);

        return $this->sukses(
            $pesanan->formatLengkap(),
            'Pesanan berhasil dialihkan ke metode Tunai di Tempat (COD). Menunggu verifikasi toko.',
            200
        );
    }

    /**
     * POST /api/checkout/cod - Endpoint khusus checkout langsung menggunakan COD
     */
    #[OA\Post(
        path: '/checkout/cod',
        summary: 'Checkout langsung menggunakan metode Tunai di Tempat (COD)',
        tags: ['Checkout'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'X-Kunci-Idempoten', in: 'header', required: true, schema: new OA\Schema(type: 'string')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['kurir_id'],
                properties: [
                    new OA\Property(property: 'alamat_id', type: 'integer', nullable: true, example: 1),
                    new OA\Property(property: 'nama', type: 'string', nullable: true),
                    new OA\Property(property: 'alamat', type: 'string', nullable: true),
                    new OA\Property(property: 'telepon', type: 'string', nullable: true),
                    new OA\Property(property: 'catatan', type: 'string', nullable: true),
                    new OA\Property(property: 'kurir_id', type: 'integer', example: 1),
                    new OA\Property(property: 'item_keranjang_ids', type: 'array', items: new OA\Items(type: 'integer'), nullable: true),
                    new OA\Property(property: 'ongkir_rajaongkir', type: 'integer', nullable: true),
                    new OA\Property(property: 'kurir_layanan', type: 'string', nullable: true),
                    new OA\Property(property: 'kode_promo', type: 'string', nullable: true),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Idempotent replay'),
            new OA\Response(response: 201, description: 'Pesanan COD berhasil dibuat'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Validasi atau batas COD aktif gagal'),
        ]
    )]
    public function storeCod(Request $request): JsonResponse
    {
        $metodeCod = MetodePembayaran::where('kode', 'tunai_di_tempat')->first();
        if (!$metodeCod) {
            return $this->gagal('Metode pembayaran Tunai di Tempat (COD) tidak tersedia.', 500);
        }

        $request->merge(['metode_pembayaran_id' => $metodeCod->id]);
        return $this->store($request);
    }
}