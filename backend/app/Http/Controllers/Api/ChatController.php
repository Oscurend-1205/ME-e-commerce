<?php

namespace App\Http\Controllers\Api;

use App\Support\Media;
use App\Http\Controllers\Controller;
use App\Models\AnggotaPercakapan;
use App\Models\Pelanggan;
use App\Models\Percakapan;
use App\Models\PerangkatFcm;
use App\Models\Pertemanan;
use App\Models\PesanChat;
use App\Models\Produk;
use App\Services\LayananFcm;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;

/**
 * Obrolan pribadi (antar teman) dan grup (dibuat dari kontak teman).
 * Klien memakai polling: GET /chat/ringkasan untuk badge/notifikasi,
 * GET /chat/percakapan/{id}/pesan?setelah_id=N untuk pesan baru.
 */
class ChatController extends Controller
{
    use ApiResponse;

    private const BATAS_ANGGOTA_GRUP = 50;

    /** Detik indikator "sedang mengetik" dianggap masih berlaku. */
    private const DETIK_MENGETIK = 6;

    private function saya(Request $request): Pelanggan
    {
        return $request->attributes->get('pelanggan');
    }

    private function percakapanSaya(Request $request, int $id): ?Percakapan
    {
        return Percakapan::where('id', $id)
            ->whereHas('anggota', fn ($q) => $q->where('pelanggan_id', $this->saya($request)->id))
            ->first();
    }

    private function jumlahBelumDibaca(AnggotaPercakapan $anggota): int
    {
        return PesanChat::where('percakapan_id', $anggota->percakapan_id)
            ->where('id', '>', $anggota->terakhir_dibaca_id)
            ->where(fn ($q) => $q->whereNull('pengirim_id')->orWhere('pengirim_id', '!=', $anggota->pelanggan_id))
            ->count();
    }

    private function formatPercakapan(Percakapan $p, int $sayaId, bool $denganAnggota = false): array
    {
        $p->loadMissing(['anggota.pelanggan']);
        $lawan = null;
        if ($p->tipe === Percakapan::PRIBADI) {
            $lawan = $p->anggota->firstWhere('pelanggan_id', '!=', $sayaId)?->pelanggan;
        }
        $keanggotaan = $p->anggota->firstWhere('pelanggan_id', $sayaId);
        $terakhir = $p->pesan()->with('pengirim')->latest('id')->first();

        $data = [
            'id' => $p->id,
            'tipe' => $p->tipe,
            'nama' => $p->tipe === Percakapan::GRUP ? $p->nama : ($lawan?->nama ?? 'Pengguna ME'),
            'foto' => $p->tipe === Percakapan::GRUP ? $p->foto_url : $lawan?->foto,
            'latar_url' => $p->tipe === Percakapan::GRUP ? $p->latar_url : null,
            'lawan' => $lawan?->profilPublik(),
            'jumlah_anggota' => $p->anggota->count(),
            'peran_saya' => $keanggotaan?->peran,
            'belum_dibaca' => $keanggotaan ? $this->jumlahBelumDibaca($keanggotaan) : 0,
            'pesan_terakhir' => $terakhir ? [
                'id' => $terakhir->id,
                'isi' => $terakhir->isiTampil(),
                'jenis' => $terakhir->jenis,
                'pengirim_nama' => $terakhir->pengirim?->nama,
                'milik_saya' => $terakhir->pengirim_id === $sayaId,
                'dibuat_pada' => $terakhir->created_at?->toIso8601String(),
            ] : null,
            'diperbarui_pada' => ($p->pesan_terakhir_pada ?? $p->created_at)?->toIso8601String(),
        ];

        if ($denganAnggota) {
            $data['anggota'] = $p->anggota
                ->sortBy(fn (AnggotaPercakapan $a) => [$a->peran !== 'admin', $a->pelanggan?->nama])
                ->map(fn (AnggotaPercakapan $a) => array_merge(
                    $a->pelanggan?->profilPublik() ?? ['id' => $a->pelanggan_id, 'nama' => 'Pengguna ME'],
                    ['peran' => $a->peran]
                ))
                ->values()
                ->all();
        }

        return $data;
    }

    private function kirimPesanSistem(Percakapan $p, string $isi, ?int $pengirimId = null): PesanChat
    {
        $pesan = PesanChat::create([
            'percakapan_id' => $p->id,
            'pengirim_id' => $pengirimId,
            'jenis' => 'sistem',
            'isi' => $isi,
        ]);
        $p->update(['pesan_terakhir_pada' => $pesan->created_at]);

        return $pesan;
    }

    /** POST /api/chat/perangkat {token} — simpan token FCM perangkat ini untuk akun saya. */
    #[OA\Post(
        path: '/chat/perangkat',
        summary: 'Daftarkan token FCM perangkat untuk notifikasi push',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['token'],
                properties: [
                    new OA\Property(property: 'token', type: 'string', example: 'fcm-device-token-...'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Perangkat terdaftar'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Token perangkat tidak valid'),
        ]
    )]
    public function daftarPerangkat(Request $request): JsonResponse
    {
        $token = trim((string) $request->input('token', ''));
        if ($token === '' || mb_strlen($token) > 512) {
            return $this->gagal('Token perangkat tidak valid.', 422);
        }
        // updateOrCreate: bila perangkat dipakai akun lain, token berpindah pemilik.
        PerangkatFcm::updateOrCreate(
            ['token' => $token],
            ['pelanggan_id' => $this->saya($request)->id, 'platform' => 'android']
        );

        return $this->sukses(null, 'Perangkat terdaftar');
    }

    /** DELETE /api/chat/perangkat {token} — dipanggil saat logout. */
    #[OA\Delete(
        path: '/chat/perangkat',
        summary: 'Lepas token FCM perangkat saat logout',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['token'],
                properties: [
                    new OA\Property(property: 'token', type: 'string', example: 'fcm-device-token-...'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Perangkat dilepas'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function hapusPerangkat(Request $request): JsonResponse
    {
        PerangkatFcm::where('token', (string) $request->input('token', ''))
            ->where('pelanggan_id', $this->saya($request)->id)
            ->delete();

        return $this->sukses(null, 'Perangkat dilepas');
    }

    /** GET /api/chat/ringkasan — angka badge & penanda untuk notifikasi lokal. */
    #[OA\Get(
        path: '/chat/ringkasan',
        summary: 'Ambil ringkasan badge pesan belum dibaca & permintaan pertemanan',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Ringkasan chat berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function ringkasan(Request $request): JsonResponse
    {
        $sayaId = $this->saya($request)->id;

        $permintaan = Pertemanan::where('penerima_id', $sayaId)
            ->where('status', Pertemanan::MENUNGGU)
            ->whereHas('pengirim', fn ($q) => $q->whereNull('dihapus_pada'));

        $belumDibaca = 0;
        $pesanTerbaru = null;
        foreach (AnggotaPercakapan::where('pelanggan_id', $sayaId)->get() as $anggota) {
            $belumDibaca += $this->jumlahBelumDibaca($anggota);
            // Klien yang memeriksa ringkasan berarti pesan sudah sampai di perangkat ini.
            $maksId = (int) PesanChat::where('percakapan_id', $anggota->percakapan_id)->max('id');
            if ($maksId > $anggota->terakhir_diterima_id) {
                $anggota->update(['terakhir_diterima_id' => $maksId]);
            }
        }
        $pesanTerbaruModel = PesanChat::with('pengirim')
            ->whereIn('percakapan_id', AnggotaPercakapan::where('pelanggan_id', $sayaId)->select('percakapan_id'))
            ->where('pengirim_id', '!=', $sayaId)
            ->where('jenis', 'teks')
            ->whereNull('dihapus_pada')
            ->latest('id')
            ->first();
        if ($pesanTerbaruModel) {
            $pesanTerbaru = [
                'id' => $pesanTerbaruModel->id,
                'percakapan_id' => $pesanTerbaruModel->percakapan_id,
                'pengirim_nama' => $pesanTerbaruModel->pengirim?->nama,
                'isi' => mb_strimwidth($pesanTerbaruModel->isi, 0, 120, '…'),
            ];
        }
        $permintaanTerbaru = (clone $permintaan)->with('pengirim')->latest('updated_at')->first();

        return $this->sukses([
            'permintaan_masuk' => (clone $permintaan)->count(),
            'belum_dibaca' => $belumDibaca,
            'permintaan_terbaru' => $permintaanTerbaru ? [
                'id' => $permintaanTerbaru->id,
                'pengirim_nama' => $permintaanTerbaru->pengirim?->nama,
                'dikirim_pada' => $permintaanTerbaru->updated_at?->toIso8601String(),
            ] : null,
            'pesan_terbaru' => $pesanTerbaru,
        ], 'Ringkasan chat berhasil diambil', 200);
    }

    /** GET /api/chat/percakapan */
    #[OA\Get(
        path: '/chat/percakapan',
        summary: 'Ambil daftar percakapan pribadi dan grup',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Daftar percakapan berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function daftar(Request $request): JsonResponse
    {
        $sayaId = $this->saya($request)->id;
        $daftar = Percakapan::with(['anggota.pelanggan'])
            ->whereHas('anggota', fn ($q) => $q->where('pelanggan_id', $sayaId))
            ->orderByRaw('COALESCE(pesan_terakhir_pada, created_at) DESC')
            ->get()
            ->map(fn (Percakapan $p) => $this->formatPercakapan($p, $sayaId))
            ->values();

        return $this->sukses($daftar, 'Daftar percakapan berhasil diambil', 200);
    }

    /** POST /api/chat/percakapan/pribadi {teman_id} — buka (atau buat) obrolan dengan teman. */
    #[OA\Post(
        path: '/chat/percakapan/pribadi',
        summary: 'Buka atau buat percakapan pribadi dengan teman',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['teman_id'],
                properties: [
                    new OA\Property(property: 'teman_id', type: 'integer', example: 2),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Percakapan siap'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Hanya dapat mengobrol dengan teman'),
        ]
    )]
    public function bukaPribadi(Request $request): JsonResponse
    {
        $sayaId = $this->saya($request)->id;
        $temanId = (int) $request->input('teman_id', 0);

        if ($temanId === $sayaId || !Pertemanan::sudahBerteman($sayaId, $temanId)) {
            return $this->gagal('Anda hanya dapat mengobrol dengan pengguna yang sudah menjadi teman.', 403);
        }

        $percakapan = DB::transaction(function () use ($sayaId, $temanId) {
            $p = Percakapan::firstOrCreate(
                ['kunci_pribadi' => Percakapan::kunciPribadi($sayaId, $temanId)],
                ['tipe' => Percakapan::PRIBADI, 'dibuat_oleh' => $sayaId]
            );
            foreach ([$sayaId, $temanId] as $id) {
                AnggotaPercakapan::firstOrCreate(
                    ['percakapan_id' => $p->id, 'pelanggan_id' => $id],
                    ['peran' => 'anggota']
                );
            }

            return $p;
        });

        return $this->sukses($this->formatPercakapan($percakapan->fresh(), $sayaId, true), 'Percakapan siap', 200);
    }

    /** POST /api/chat/percakapan/grup {nama, anggota_ids[]} — anggota wajib teman pembuat grup. */
    #[OA\Post(
        path: '/chat/percakapan/grup',
        summary: 'Buat grup obrolan baru dari daftar teman',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['nama', 'anggota_ids'],
                properties: [
                    new OA\Property(property: 'nama', type: 'string', example: 'Grup Belanja'),
                    new OA\Property(property: 'anggota_ids', type: 'array', items: new OA\Items(type: 'integer'), example: [2, 3]),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Grup berhasil dibuat'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Validasi grup gagal'),
        ]
    )]
    public function buatGrup(Request $request): JsonResponse
    {
        $saya = $this->saya($request);
        $validator = Validator::make($request->all(), [
            'nama' => 'required|string|max:100',
            'anggota_ids' => 'required|array|min:1|max:' . (self::BATAS_ANGGOTA_GRUP - 1),
            'anggota_ids.*' => 'integer|distinct',
        ], [
            'nama.required' => 'Nama grup wajib diisi.',
            'anggota_ids.required' => 'Pilih minimal satu teman untuk grup.',
            'anggota_ids.min' => 'Pilih minimal satu teman untuk grup.',
        ]);
        if ($validator->fails()) {
            return $this->gagal('Validasi grup gagal.', 422, $validator->errors());
        }

        $anggotaIds = array_values(array_diff(array_map('intval', $request->input('anggota_ids')), [$saya->id]));
        $bukanTeman = array_diff($anggotaIds, Pertemanan::idTeman($saya->id));
        if (empty($anggotaIds) || !empty($bukanTeman)) {
            return $this->gagal('Anggota grup hanya dapat dipilih dari daftar teman Anda.', 422);
        }

        $percakapan = DB::transaction(function () use ($saya, $anggotaIds, $request) {
            $p = Percakapan::create([
                'tipe' => Percakapan::GRUP,
                'nama' => trim((string) $request->input('nama')),
                'dibuat_oleh' => $saya->id,
            ]);
            AnggotaPercakapan::create(['percakapan_id' => $p->id, 'pelanggan_id' => $saya->id, 'peran' => 'admin']);
            foreach ($anggotaIds as $id) {
                AnggotaPercakapan::create(['percakapan_id' => $p->id, 'pelanggan_id' => $id, 'peran' => 'anggota']);
            }
            $this->kirimPesanSistem($p, "{$saya->nama} membuat grup \"{$p->nama}\"", $saya->id);

            return $p;
        });

        return $this->sukses($this->formatPercakapan($percakapan->fresh(), $saya->id, true), 'Grup berhasil dibuat', 201);
    }

    /** GET /api/chat/percakapan/{id} — detail + anggota. */
    #[OA\Get(
        path: '/chat/percakapan/{id}',
        summary: 'Ambil detail percakapan beserta daftar anggota',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Detail percakapan'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Percakapan tidak ditemukan'),
        ]
    )]
    public function detail(Request $request, int $id): JsonResponse
    {
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }

        return $this->sukses($this->formatPercakapan($p, $this->saya($request)->id, true), 'Detail percakapan', 200);
    }

    /**
     * GET /api/chat/percakapan/{id}/pesan?setelah_id=N (pesan baru) atau ?sebelum_id=N (riwayat lama).
     * Sekaligus menandai pesan sebagai sudah dibaca.
     */
    #[OA\Get(
        path: '/chat/percakapan/{id}/pesan',
        summary: 'Ambil daftar pesan percakapan (polling atau paginasi riwayat) & tandai terbaca',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
            new OA\Parameter(name: 'setelah_id', in: 'query', required: false, schema: new OA\Schema(type: 'integer')),
            new OA\Parameter(name: 'sebelum_id', in: 'query', required: false, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Pesan berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Percakapan tidak ditemukan'),
        ]
    )]
    public function pesan(Request $request, int $id): JsonResponse
    {
        $sayaId = $this->saya($request)->id;
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }

        $query = PesanChat::with(['pengirim', 'produk.kategori', 'balasan.pengirim'])->where('percakapan_id', $p->id);
        $setelah = (int) $request->query('setelah_id', 0);
        $sebelum = (int) $request->query('sebelum_id', 0);

        if ($setelah > 0) {
            $daftar = $query->where('id', '>', $setelah)->orderBy('id')->limit(100)->get();
        } else {
            if ($sebelum > 0) {
                $query->where('id', '<', $sebelum);
            }
            $daftar = $query->orderByDesc('id')->limit(50)->get()->reverse()->values();
        }

        $maksId = (int) $daftar->max('id');
        if ($maksId > 0) {
            AnggotaPercakapan::where('percakapan_id', $p->id)
                ->where('pelanggan_id', $sayaId)
                ->where('terakhir_dibaca_id', '<', $maksId)
                ->update(['terakhir_dibaca_id' => $maksId]);
            AnggotaPercakapan::where('percakapan_id', $p->id)
                ->where('pelanggan_id', $sayaId)
                ->where('terakhir_diterima_id', '<', $maksId)
                ->update(['terakhir_diterima_id' => $maksId]);
        }

        return $this->sukses(
            $daftar->map(fn (PesanChat $m) => $m->format($sayaId))->values(),
            'Pesan berhasil diambil',
            200
        );
    }

    /** POST /api/chat/percakapan/{id}/pesan — mendukung teks/link, gambar, dokumen, atau produk katalog. */
    #[OA\Post(
        path: '/chat/percakapan/{id}/pesan',
        summary: 'Kirim pesan (teks, gambar, dokumen, atau kartu produk)',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\MediaType(
                mediaType: 'multipart/form-data',
                schema: new OA\Schema(
                    properties: [
                        new OA\Property(property: 'jenis', type: 'string', enum: ['teks', 'gambar', 'dokumen', 'produk'], default: 'teks'),
                        new OA\Property(property: 'isi', type: 'string', nullable: true, example: 'Halo!'),
                        new OA\Property(property: 'file', type: 'string', format: 'binary', nullable: true, description: 'Wajib untuk jenis gambar/dokumen'),
                        new OA\Property(property: 'produk_id', type: 'integer', nullable: true, description: 'Wajib untuk jenis produk'),
                        new OA\Property(property: 'balas_id', type: 'integer', nullable: true),
                        new OA\Property(property: 'tag_ids', type: 'array', items: new OA\Items(type: 'integer'), nullable: true),
                    ]
                )
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Pesan terkirim'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Tidak lagi berteman pada obrolan pribadi'),
            new OA\Response(response: 404, description: 'Percakapan atau produk tidak ditemukan'),
            new OA\Response(response: 422, description: 'Validasi pesan gagal'),
        ]
    )]
    public function kirim(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }

        $jenis = strtolower(trim((string) $request->input('jenis', 'teks')));
        if (!in_array($jenis, ['teks', 'gambar', 'dokumen', 'produk'], true)) {
            return $this->gagal('Jenis pesan tidak valid.', 422);
        }

        $isi = trim((string) $request->input('isi', ''));
        $lampiran = null;
        $namaLampiran = null;
        $ukuranLampiran = null;
        $produkId = null;

        if ($jenis === 'teks') {
            if ($isi === '') {
                return $this->gagal('Pesan tidak boleh kosong.', 422);
            }
            if (mb_strlen($isi) > 2000) {
                return $this->gagal('Pesan maksimal 2000 karakter.', 422);
            }
        } elseif ($jenis === 'gambar') {
            $validator = Validator::make($request->all(), [
                'file' => 'required|image|mimes:jpg,jpeg,png,webp,gif|max:8192',
            ], ['file.required' => 'File gambar wajib dipilih.']);
            if ($validator->fails()) {
                return $this->gagal($validator->errors()->first(), 422, $validator->errors());
            }
            $file = $request->file('file');
            $path = $file->store('chat', Media::disk());
            $lampiran = basename($path);
            $namaLampiran = $file->getClientOriginalName();
            $ukuranLampiran = (int) $file->getSize();
            if ($isi === '') {
                $isi = 'Mengirim foto';
            }
        } elseif ($jenis === 'dokumen') {
            $validator = Validator::make($request->all(), [
                'file' => 'required|file|mimes:pdf,doc,docx,xls,xlsx,ppt,pptx,txt,zip,rar,csv|max:10240',
            ], ['file.required' => 'Dokumen wajib dipilih.']);
            if ($validator->fails()) {
                return $this->gagal($validator->errors()->first(), 422, $validator->errors());
            }
            $file = $request->file('file');
            $path = $file->store('chat', Media::disk());
            $lampiran = basename($path);
            $namaLampiran = $file->getClientOriginalName();
            $ukuranLampiran = (int) $file->getSize();
            if ($isi === '') {
                $isi = $namaLampiran ?: 'Mengirim dokumen';
            }
        } elseif ($jenis === 'produk') {
            $produkId = (int) $request->input('produk_id', 0);
            $produk = Produk::find($produkId);
            if (!$produk) {
                return $this->gagal('Produk tidak ditemukan.', 404);
            }
            if ($isi === '') {
                $isi = "Membagikan produk: {$produk->nama}";
            }
        }

        $balasId = null;
        if ($request->filled('balas_id')) {
            $balasId = (int) $request->input('balas_id');
            if (!PesanChat::where('id', $balasId)->where('percakapan_id', $p->id)->exists()) {
                return $this->gagal('Pesan yang dibalas tidak ditemukan.', 422);
            }
        }

        // Tag (@): hanya anggota percakapan ini selain diri sendiri.
        $tag = [];
        $tagIds = array_values(array_unique(array_map('intval', (array) $request->input('tag_ids', []))));
        if (!empty($tagIds)) {
            $tag = Pelanggan::whereIn('id', $tagIds)
                ->whereIn('id', $p->anggota()->where('pelanggan_id', '!=', $saya->id)->select('pelanggan_id'))
                ->get(['id', 'nama'])
                ->map(fn (Pelanggan $x) => ['id' => $x->id, 'nama' => $x->nama])
                ->values()
                ->all();
        }

        if ($p->tipe === Percakapan::PRIBADI) {
            $lawanId = $p->anggota()->where('pelanggan_id', '!=', $saya->id)->value('pelanggan_id');
            if (!$lawanId || !Pertemanan::sudahBerteman($saya->id, (int) $lawanId)) {
                return $this->gagal('Anda tidak lagi berteman dengan pengguna ini.', 403);
            }
        }

        $pesan = DB::transaction(function () use ($p, $saya, $jenis, $isi, $lampiran, $namaLampiran, $ukuranLampiran, $produkId, $balasId, $tag) {
            $pesan = PesanChat::create([
                'percakapan_id' => $p->id,
                'pengirim_id' => $saya->id,
                'jenis' => $jenis,
                'isi' => $isi,
                'lampiran' => $lampiran,
                'nama_lampiran' => $namaLampiran,
                'ukuran_lampiran' => $ukuranLampiran,
                'produk_id' => $produkId,
                'balas_id' => $balasId,
                'tag' => $tag ?: null,
            ]);
            $p->update(['pesan_terakhir_pada' => $pesan->created_at]);
            AnggotaPercakapan::where('percakapan_id', $p->id)
                ->where('pelanggan_id', $saya->id)
                ->update(['terakhir_dibaca_id' => $pesan->id]);

            return $pesan;
        });

        $penerima = AnggotaPercakapan::where('percakapan_id', $p->id)
            ->where('pelanggan_id', '!=', $saya->id)
            ->pluck('pelanggan_id')
            ->all();
        $grup = $p->tipe === Percakapan::GRUP;
        $idDitag = array_column($tag, 'id');
        $dataFcm = ['tipe' => 'chat', 'percakapan_id' => (string) $p->id];
        $ringkas = mb_strimwidth($isi, 0, 120, '…');
        LayananFcm::kirimSetelahRespons(
            array_values(array_diff($penerima, $idDitag)),
            $grup ? ($p->nama ?: 'Grup') : $saya->nama,
            ($grup ? $saya->nama . ': ' : '') . $ringkas,
            $dataFcm
        );
        if (!empty($idDitag)) {
            LayananFcm::kirimSetelahRespons(
                $idDitag,
                $grup ? ($p->nama ?: 'Grup') : $saya->nama,
                "{$saya->nama} menyebut Anda: " . $ringkas,
                $dataFcm
            );
        }

        return $this->sukses($pesan->load(['pengirim', 'produk.kategori', 'balasan.pengirim'])->format($saya->id), 'Pesan terkirim', 201);
    }

    /** POST /api/chat/percakapan/{id}/anggota {anggota_ids[]} — admin grup menambah teman. */
    #[OA\Post(
        path: '/chat/percakapan/{id}/anggota',
        summary: 'Tambah anggota baru ke grup (khusus admin grup)',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['anggota_ids'],
                properties: [
                    new OA\Property(property: 'anggota_ids', type: 'array', items: new OA\Items(type: 'integer'), example: [4]),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Anggota berhasil ditambahkan'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Hanya admin grup yang dapat menambah anggota'),
            new OA\Response(response: 404, description: 'Grup tidak ditemukan'),
            new OA\Response(response: 422, description: 'Validasi anggota gagal'),
        ]
    )]
    public function tambahAnggota(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p || $p->tipe !== Percakapan::GRUP) {
            return $this->gagal('Grup tidak ditemukan.', 404);
        }
        if ($p->keanggotaan($saya->id)?->peran !== 'admin') {
            return $this->gagal('Hanya admin grup yang dapat menambah anggota.', 403);
        }

        $ids = array_values(array_unique(array_map('intval', (array) $request->input('anggota_ids', []))));
        $sudahAda = $p->anggota()->pluck('pelanggan_id')->all();
        $baru = array_values(array_diff($ids, $sudahAda, [$saya->id]));
        if (empty($baru)) {
            return $this->gagal('Pilih teman yang belum menjadi anggota grup.', 422);
        }
        if (!empty(array_diff($baru, Pertemanan::idTeman($saya->id)))) {
            return $this->gagal('Anggota baru hanya dapat dipilih dari daftar teman Anda.', 422);
        }
        if (count($sudahAda) + count($baru) > self::BATAS_ANGGOTA_GRUP) {
            return $this->gagal('Anggota grup maksimal ' . self::BATAS_ANGGOTA_GRUP . ' orang.', 422);
        }

        DB::transaction(function () use ($p, $baru, $saya) {
            foreach ($baru as $pid) {
                AnggotaPercakapan::create(['percakapan_id' => $p->id, 'pelanggan_id' => $pid, 'peran' => 'anggota']);
            }
            $nama = Pelanggan::whereIn('id', $baru)->pluck('nama')->implode(', ');
            $this->kirimPesanSistem($p, "{$saya->nama} menambahkan {$nama}", $saya->id);
        });

        return $this->sukses($this->formatPercakapan($p->fresh(), $saya->id, true), 'Anggota berhasil ditambahkan', 200);
    }

    /** POST /api/chat/percakapan/{id}/mengetik — tandai saya sedang mengetik (berlaku beberapa detik). */
    #[OA\Post(
        path: '/chat/percakapan/{id}/mengetik',
        summary: 'Kirim sinyal indikator sedang mengetik',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'OK'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Percakapan tidak ditemukan'),
        ]
    )]
    public function mengetik(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }
        Cache::put("chat:mengetik:{$p->id}:{$saya->id}", $saya->nama, now()->addSeconds(self::DETIK_MENGETIK));

        return $this->sukses(null, 'OK', 200);
    }

    /**
     * GET /api/chat/percakapan/{id}/status — yang sedang mengetik, status terkirim/dibaca
     * anggota lain, dan pesan yang baru dihapus (untuk menyegarkan tampilan klien).
     */
    #[OA\Get(
        path: '/chat/percakapan/{id}/status',
        summary: 'Ambil status mengetik, tanda terkirim/dibaca & ID pesan terhapus',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Status percakapan'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Percakapan tidak ditemukan'),
        ]
    )]
    public function status(Request $request, int $id): JsonResponse
    {
        $sayaId = $this->saya($request)->id;
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }

        $lain = $p->anggota()->with('pelanggan:id,nama')->where('pelanggan_id', '!=', $sayaId)->get();

        $mengetik = [];
        foreach ($lain as $a) {
            if (Cache::has("chat:mengetik:{$p->id}:{$a->pelanggan_id}")) {
                $mengetik[] = ['id' => $a->pelanggan_id, 'nama' => $a->pelanggan?->nama ?? 'Pengguna ME'];
            }
        }

        $dihapus = PesanChat::where('percakapan_id', $p->id)
            ->whereNotNull('dihapus_pada')
            ->orderByDesc('id')
            ->limit(200)
            ->pluck('id')
            ->all();

        return $this->sukses([
            'mengetik' => $mengetik,
            // Status gabungan: pesan terkirim ke SEMUA anggota lain / dibaca SEMUA anggota lain.
            'diterima_semua_id' => $lain->isEmpty() ? 0 : (int) $lain->min('terakhir_diterima_id'),
            'dibaca_semua_id' => $lain->isEmpty() ? 0 : (int) $lain->min('terakhir_dibaca_id'),
            'anggota' => $lain->map(fn (AnggotaPercakapan $a) => [
                'id' => $a->pelanggan_id,
                'nama' => $a->pelanggan?->nama ?? 'Pengguna ME',
                'diterima_id' => (int) $a->terakhir_diterima_id,
                'dibaca_id' => (int) $a->terakhir_dibaca_id,
            ])->values()->all(),
            'dihapus_ids' => $dihapus,
        ], 'Status percakapan', 200);
    }

    /** DELETE /api/chat/percakapan/{id}/pesan/{pesanId} — hapus untuk semua (pengirim, atau admin grup). */
    #[OA\Delete(
        path: '/chat/percakapan/{id}/pesan/{pesanId}',
        summary: 'Hapus pesan untuk semua anggota (pengirim atau admin grup)',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
            new OA\Parameter(name: 'pesanId', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Pesan dihapus'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Bukan pemilik pesan atau admin grup'),
            new OA\Response(response: 404, description: 'Percakapan atau pesan tidak ditemukan'),
        ]
    )]
    public function hapusPesan(Request $request, int $id, int $pesanId): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p) {
            return $this->gagal('Percakapan tidak ditemukan.', 404);
        }
        $pesan = PesanChat::where('percakapan_id', $p->id)->where('id', $pesanId)->first();
        if (!$pesan || $pesan->jenis === 'sistem') {
            return $this->gagal('Pesan tidak ditemukan.', 404);
        }

        $pemilik = $pesan->pengirim_id === $saya->id;
        $adminGrup = $p->tipe === Percakapan::GRUP && $p->keanggotaan($saya->id)?->peran === 'admin';
        if (!$pemilik && !$adminGrup) {
            return $this->gagal('Anda hanya dapat menghapus pesan Anda sendiri.', 403);
        }

        if (!$pesan->dihapus()) {
            if (filled($pesan->lampiran) && !str_starts_with($pesan->lampiran, 'http')) {
                Storage::disk(Media::disk())->delete('chat/' . basename($pesan->lampiran));
            }
            $pesan->update(['dihapus_pada' => now()]);
        }

        return $this->sukses(['id' => $pesan->id], 'Pesan dihapus', 200);
    }

    /** POST /api/chat/percakapan/{id}/admin {anggota_id} — admin grup mengangkat anggota jadi admin. */
    #[OA\Post(
        path: '/chat/percakapan/{id}/admin',
        summary: 'Angkat anggota grup menjadi admin (khusus admin grup)',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['anggota_id'],
                properties: [
                    new OA\Property(property: 'anggota_id', type: 'integer', example: 2),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Admin berhasil ditambahkan'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Hanya admin grup yang dapat menambah admin'),
            new OA\Response(response: 404, description: 'Grup tidak ditemukan'),
            new OA\Response(response: 422, description: 'Bukan anggota atau sudah admin'),
        ]
    )]
    public function jadikanAdmin(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p || $p->tipe !== Percakapan::GRUP) {
            return $this->gagal('Grup tidak ditemukan.', 404);
        }
        if ($p->keanggotaan($saya->id)?->peran !== 'admin') {
            return $this->gagal('Hanya admin grup yang dapat menambah admin.', 403);
        }

        $target = $p->keanggotaan((int) $request->input('anggota_id', 0));
        if (!$target) {
            return $this->gagal('Pengguna bukan anggota grup ini.', 422);
        }
        if ($target->peran === 'admin') {
            return $this->gagal('Pengguna ini sudah menjadi admin.', 422);
        }

        DB::transaction(function () use ($p, $target, $saya) {
            $target->update(['peran' => 'admin']);
            $nama = Pelanggan::where('id', $target->pelanggan_id)->value('nama') ?? 'Anggota';
            $this->kirimPesanSistem($p, "{$saya->nama} menjadikan {$nama} sebagai admin", $saya->id);
        });

        return $this->sukses($this->formatPercakapan($p->fresh(), $saya->id, true), 'Admin berhasil ditambahkan', 200);
    }

    /**
     * POST /api/chat/percakapan/{id}/profil (multipart) — admin grup mengubah nama, foto, dan latar.
     * Field: nama, foto (gambar), latar (gambar), hapus_foto, hapus_latar.
     */
    #[OA\Post(
        path: '/chat/percakapan/{id}/profil',
        summary: 'Ubah nama, foto, atau latar belakang grup (khusus admin grup)',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\MediaType(
                mediaType: 'multipart/form-data',
                schema: new OA\Schema(
                    properties: [
                        new OA\Property(property: 'nama', type: 'string', nullable: true),
                        new OA\Property(property: 'foto', type: 'string', format: 'binary', nullable: true),
                        new OA\Property(property: 'latar', type: 'string', format: 'binary', nullable: true),
                        new OA\Property(property: 'hapus_foto', type: 'boolean', nullable: true),
                        new OA\Property(property: 'hapus_latar', type: 'boolean', nullable: true),
                    ]
                )
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Profil grup diperbarui'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 403, description: 'Hanya admin grup yang dapat mengubah profil'),
            new OA\Response(response: 404, description: 'Grup tidak ditemukan'),
            new OA\Response(response: 422, description: 'Validasi atau tidak ada perubahan'),
        ]
    )]
    public function ubahProfilGrup(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p || $p->tipe !== Percakapan::GRUP) {
            return $this->gagal('Grup tidak ditemukan.', 404);
        }
        if ($p->keanggotaan($saya->id)?->peran !== 'admin') {
            return $this->gagal('Hanya admin grup yang dapat mengubah profil grup.', 403);
        }

        $validator = Validator::make($request->all(), [
            'nama' => 'nullable|string|max:100',
            'foto' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
            'latar' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:8192',
        ]);
        if ($validator->fails()) {
            return $this->gagal($validator->errors()->first(), 422, $validator->errors());
        }

        $ubah = [];
        $catatan = [];

        $nama = trim((string) $request->input('nama', ''));
        if ($request->has('nama') && $nama === '') {
            return $this->gagal('Nama grup tidak boleh kosong.', 422);
        }
        if ($nama !== '' && $nama !== $p->nama) {
            $ubah['nama'] = $nama;
            $catatan[] = "{$saya->nama} mengubah nama grup menjadi \"{$nama}\"";
        }

        foreach (['foto', 'latar'] as $kolom) {
            if ($request->hasFile($kolom)) {
                $ubah[$kolom] = basename($request->file($kolom)->store('chat', Media::disk()));
                $catatan[] = "{$saya->nama} mengubah {$kolom} grup";
            } elseif ($request->boolean("hapus_{$kolom}") && filled($p->{$kolom})) {
                $ubah[$kolom] = null;
                $catatan[] = "{$saya->nama} menghapus {$kolom} grup";
            }
        }

        if (empty($ubah)) {
            return $this->gagal('Tidak ada perubahan untuk disimpan.', 422);
        }

        $lama = ['foto' => $p->foto, 'latar' => $p->latar];
        DB::transaction(function () use ($p, $ubah, $catatan, $saya) {
            $p->update($ubah);
            foreach ($catatan as $teks) {
                $this->kirimPesanSistem($p, $teks, $saya->id);
            }
        });
        foreach ($lama as $kolom => $berkasLama) {
            if (array_key_exists($kolom, $ubah) && filled($berkasLama)) {
                Storage::disk(Media::disk())->delete('chat/' . basename($berkasLama));
            }
        }

        return $this->sukses($this->formatPercakapan($p->fresh(), $saya->id, true), 'Profil grup diperbarui', 200);
    }

    /** POST /api/chat/percakapan/{id}/keluar — keluar dari grup. */
    #[OA\Post(
        path: '/chat/percakapan/{id}/keluar',
        summary: 'Keluar dari grup percakapan',
        tags: ['Chat & Pertemanan'],
        security: [['bearerAuth' => []]],
        parameters: [
            new OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer')),
        ],
        responses: [
            new OA\Response(response: 200, description: 'Anda telah keluar dari grup'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 404, description: 'Grup tidak ditemukan'),
        ]
    )]
    public function keluar(Request $request, int $id): JsonResponse
    {
        $saya = $this->saya($request);
        $p = $this->percakapanSaya($request, $id);
        if (!$p || $p->tipe !== Percakapan::GRUP) {
            return $this->gagal('Grup tidak ditemukan.', 404);
        }

        DB::transaction(function () use ($p, $saya) {
            $keanggotaan = $p->keanggotaan($saya->id);
            $wasAdmin = $keanggotaan?->peran === 'admin';
            $keanggotaan?->delete();

            $sisa = $p->anggota()->orderBy('id')->get();
            if ($sisa->isEmpty()) {
                $p->delete();

                return;
            }
            if ($wasAdmin && !$sisa->contains('peran', 'admin')) {
                $sisa->first()->update(['peran' => 'admin']);
            }
            $this->kirimPesanSistem($p, "{$saya->nama} keluar dari grup");
        });

        return $this->sukses(null, 'Anda telah keluar dari grup.', 200);
    }
}
