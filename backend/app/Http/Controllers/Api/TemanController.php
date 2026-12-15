<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pelanggan;
use App\Models\Pertemanan;
use App\Services\LayananFcm;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Pertemanan antar pelanggan berdasarkan ID profil (kode_profil).
 * Alur: kirim permintaan -> penerima melihatnya di notifikasi -> terima -> berteman.
 */
class TemanController extends Controller
{
    use ApiResponse;

    private function saya(Request $request): Pelanggan
    {
        return $request->attributes->get('pelanggan');
    }

    private static function normalisasiKode(?string $kode): string
    {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) $kode));
    }

    private function cariAktifByKode(string $kode): ?Pelanggan
    {
        return Pelanggan::where('kode_profil', self::normalisasiKode($kode))
            ->whereNull('dihapus_pada')
            ->first();
    }

    private function statusRelasi(int $saya, int $lain): array
    {
        if ($saya === $lain) {
            return ['status' => 'diri_sendiri', 'permintaan_id' => null];
        }
        $relasi = Pertemanan::antara($saya, $lain);
        if (!$relasi || $relasi->status === Pertemanan::DITOLAK) {
            return ['status' => 'belum_berteman', 'permintaan_id' => null];
        }
        if ($relasi->status === Pertemanan::DITERIMA) {
            return ['status' => 'teman', 'permintaan_id' => $relasi->id];
        }

        return [
            'status' => $relasi->pengirim_id === $saya ? 'menunggu_konfirmasi' : 'meminta_pertemanan',
            'permintaan_id' => $relasi->id,
        ];
    }

    /** GET /api/chat/profil — ID profil saya untuk dibagikan. */
    public function profilSaya(Request $request): JsonResponse
    {
        return $this->sukses($this->saya($request)->profilPublik(), 'Profil chat berhasil diambil', 200);
    }

    /** GET /api/chat/cari?kode=ME1234AB */
    public function cari(Request $request): JsonResponse
    {
        $kode = (string) $request->query('kode', '');
        if (strlen(self::normalisasiKode($kode)) < 4) {
            return $this->gagal('Masukkan ID profil yang valid (contoh: ME7K2Q9X).', 422);
        }

        $lain = $this->cariAktifByKode($kode);
        if (!$lain) {
            return $this->gagal('Pengguna dengan ID profil tersebut tidak ditemukan.', 404);
        }

        return $this->sukses(
            array_merge($lain->profilPublik(), $this->statusRelasi($this->saya($request)->id, $lain->id)),
            'Pengguna ditemukan',
            200
        );
    }

    /** POST /api/chat/teman — kirim permintaan pertemanan via ID profil. */
    public function kirimPermintaan(Request $request): JsonResponse
    {
        $saya = $this->saya($request);
        $lain = $this->cariAktifByKode((string) $request->input('kode_profil', ''));

        if (!$lain) {
            return $this->gagal('Pengguna dengan ID profil tersebut tidak ditemukan.', 404);
        }
        if ($lain->id === $saya->id) {
            return $this->gagal('Anda tidak dapat menambahkan diri sendiri sebagai teman.', 422);
        }

        $hasil = DB::transaction(function () use ($saya, $lain) {
            $relasi = Pertemanan::antara($saya->id, $lain->id);

            if ($relasi?->status === Pertemanan::DITERIMA) {
                return ['kode' => 409, 'pesan' => "Anda sudah berteman dengan {$lain->nama}."];
            }
            if ($relasi?->status === Pertemanan::MENUNGGU && $relasi->pengirim_id === $saya->id) {
                return ['kode' => 409, 'pesan' => 'Permintaan pertemanan sudah dikirim. Menunggu konfirmasi.'];
            }
            if ($relasi?->status === Pertemanan::MENUNGGU) {
                // Dia sudah lebih dulu meminta: langsung jadi teman
                $relasi->update(['status' => Pertemanan::DITERIMA, 'diterima_pada' => now()]);

                return ['kode' => 200, 'pesan' => "Anda dan {$lain->nama} sekarang berteman.", 'relasi' => $relasi];
            }

            if ($relasi) {
                // Pernah ditolak: kirim ulang sebagai permintaan baru dari saya
                $relasi->update([
                    'pengirim_id' => $saya->id,
                    'penerima_id' => $lain->id,
                    'status' => Pertemanan::MENUNGGU,
                    'diterima_pada' => null,
                ]);
            } else {
                $relasi = Pertemanan::create([
                    'pengirim_id' => $saya->id,
                    'penerima_id' => $lain->id,
                    'status' => Pertemanan::MENUNGGU,
                ]);
            }

            return ['kode' => 201, 'pesan' => "Permintaan pertemanan terkirim ke {$lain->nama}.", 'relasi' => $relasi];
        });

        if ($hasil['kode'] >= 400) {
            return $this->gagal($hasil['pesan'], $hasil['kode']);
        }

        $berteman = $hasil['kode'] === 200;
        LayananFcm::kirimSetelahRespons(
            [$lain->id],
            $berteman ? 'Teman baru' : 'Permintaan pertemanan',
            $berteman ? "{$saya->nama} sekarang berteman dengan Anda." : "{$saya->nama} ingin berteman dengan Anda.",
            ['tipe' => 'teman']
        );

        return $this->sukses(
            array_merge($lain->profilPublik(), $this->statusRelasi($saya->id, $lain->id)),
            $hasil['pesan'],
            $hasil['kode']
        );
    }

    /** GET /api/chat/teman — daftar kontak (teman yang sudah diterima). */
    public function daftarTeman(Request $request): JsonResponse
    {
        $ids = Pertemanan::idTeman($this->saya($request)->id);
        $teman = Pelanggan::whereIn('id', $ids)
            ->whereNull('dihapus_pada')
            ->orderBy('nama')
            ->get()
            ->map(fn (Pelanggan $p) => $p->profilPublik())
            ->values();

        return $this->sukses($teman, 'Daftar teman berhasil diambil', 200);
    }

    /** GET /api/chat/teman/permintaan — permintaan masuk (notifikasi) & keluar. */
    public function daftarPermintaan(Request $request): JsonResponse
    {
        $sayaId = $this->saya($request)->id;
        $format = fn (Pertemanan $p, Pelanggan $orang) => [
            'id' => $p->id,
            'pelanggan' => $orang->profilPublik(),
            'dikirim_pada' => $p->updated_at?->toIso8601String(),
        ];

        $masuk = Pertemanan::with('pengirim')
            ->where('penerima_id', $sayaId)
            ->where('status', Pertemanan::MENUNGGU)
            ->latest('updated_at')
            ->get()
            ->filter(fn (Pertemanan $p) => $p->pengirim && !$p->pengirim->sudahDihapus())
            ->map(fn (Pertemanan $p) => $format($p, $p->pengirim))
            ->values();

        $keluar = Pertemanan::with('penerima')
            ->where('pengirim_id', $sayaId)
            ->where('status', Pertemanan::MENUNGGU)
            ->latest('updated_at')
            ->get()
            ->filter(fn (Pertemanan $p) => $p->penerima && !$p->penerima->sudahDihapus())
            ->map(fn (Pertemanan $p) => $format($p, $p->penerima))
            ->values();

        return $this->sukses(['masuk' => $masuk, 'keluar' => $keluar], 'Daftar permintaan berhasil diambil', 200);
    }

    private function permintaanMasuk(Request $request, int $id): ?Pertemanan
    {
        return Pertemanan::where('id', $id)
            ->where('penerima_id', $this->saya($request)->id)
            ->where('status', Pertemanan::MENUNGGU)
            ->first();
    }

    /** POST /api/chat/teman/permintaan/{id}/terima */
    public function terima(Request $request, int $id): JsonResponse
    {
        $permintaan = $this->permintaanMasuk($request, $id);
        if (!$permintaan) {
            return $this->gagal('Permintaan pertemanan tidak ditemukan atau sudah diproses.', 404);
        }

        $permintaan->update(['status' => Pertemanan::DITERIMA, 'diterima_pada' => now()]);

        LayananFcm::kirimSetelahRespons(
            [$permintaan->pengirim_id],
            'Permintaan diterima',
            $this->saya($request)->nama . ' menerima permintaan pertemanan Anda.',
            ['tipe' => 'teman']
        );

        return $this->sukses(
            $permintaan->pengirim?->profilPublik(),
            'Permintaan diterima. Anda sekarang berteman dengan ' . ($permintaan->pengirim?->nama ?? 'pengguna ini') . '.',
            200
        );
    }

    /** POST /api/chat/teman/permintaan/{id}/tolak */
    public function tolak(Request $request, int $id): JsonResponse
    {
        $permintaan = $this->permintaanMasuk($request, $id);
        if (!$permintaan) {
            return $this->gagal('Permintaan pertemanan tidak ditemukan atau sudah diproses.', 404);
        }

        $permintaan->update(['status' => Pertemanan::DITOLAK]);

        return $this->sukses(null, 'Permintaan pertemanan ditolak.', 200);
    }

    /** DELETE /api/chat/teman/permintaan/{id} — batalkan permintaan yang saya kirim. */
    public function batal(Request $request, int $id): JsonResponse
    {
        $hapus = Pertemanan::where('id', $id)
            ->where('pengirim_id', $this->saya($request)->id)
            ->where('status', Pertemanan::MENUNGGU)
            ->delete();

        if (!$hapus) {
            return $this->gagal('Permintaan pertemanan tidak ditemukan.', 404);
        }

        return $this->sukses(null, 'Permintaan pertemanan dibatalkan.', 200);
    }

    /** DELETE /api/chat/teman/{pelangganId} — hapus dari kontak. */
    public function hapus(Request $request, int $pelangganId): JsonResponse
    {
        $relasi = Pertemanan::antara($this->saya($request)->id, $pelangganId);
        if (!$relasi || $relasi->status !== Pertemanan::DITERIMA) {
            return $this->gagal('Pengguna ini tidak ada di daftar teman Anda.', 404);
        }

        $relasi->delete();

        return $this->sukses(null, 'Teman berhasil dihapus dari kontak.', 200);
    }
}
