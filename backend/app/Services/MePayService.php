<?php

namespace App\Services;

use App\Exceptions\KonflikCheckoutException;
use App\Exceptions\MePayException;
use App\Models\DompetMePay;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Models\TransaksiMePay;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * Dompet ME Pay: saldo, top up (hanya QRIS / Virtual Account lewat Midtrans),
 * pembayaran checkout, dan refund pembatalan.
 *
 * Jaminan keamanan saldo:
 * - Saldo hanya diubah lewat UPDATE atomik (increment / decrement bersyarat), tidak pernah
 *   baca-lalu-tulis, sehingga dua permintaan bersamaan tidak bisa membuat saldo minus.
 * - Setiap mutasi punya `referensi` unik di buku besar (transaksi_me_pay): webhook ganda,
 *   polling ganda, atau klik ganda tidak mungkin mengkredit/mendebit dua kali.
 */
class MePayService
{
    public const MIN_TOPUP = 10000;

    public const MAKS_TOPUP = 2000000;

    public const MAKS_SALDO = 10000000;

    public const MAKS_TOPUP_MENUNGGU = 5;

    public const MENIT_QRIS = 15;

    public const MENIT_VA = 60;

    public const PREFIX_TOPUP = 'TOPUP-';

    /** Bank Virtual Account yang ditawarkan. */
    public const BANK_VA = [
        'bca' => 'BCA',
        'bni' => 'BNI',
        'bri' => 'BRI',
    ];

    public function __construct(private ?MidtransService $midtrans = null)
    {
        $this->midtrans ??= app(MidtransService::class);
    }

    // ------------------------------------------------------------------ saldo

    public function dompet(int $pelangganId): DompetMePay
    {
        try {
            return DompetMePay::firstOrCreate(['pelanggan_id' => $pelangganId], ['saldo' => 0]);
        } catch (UniqueConstraintViolationException) {
            // Dua permintaan pertama bersamaan: yang kalah cukup membaca dompet yang sudah dibuat.
            return DompetMePay::where('pelanggan_id', $pelangganId)->firstOrFail();
        }
    }

    public function saldo(int $pelangganId): int
    {
        return $this->dompet($pelangganId)->saldo;
    }

    /** Tambah saldo secara atomik; mengembalikan saldo terbaru. */
    private function tambahSaldo(int $pelangganId, int $nominal): int
    {
        $this->dompet($pelangganId);

        DB::table('dompet_me_pay')
            ->where('pelanggan_id', $pelangganId)
            ->increment('saldo', $nominal, ['updated_at' => now()]);

        return (int) DB::table('dompet_me_pay')->where('pelanggan_id', $pelangganId)->value('saldo');
    }

    /** Kurangi saldo secara atomik; null bila saldo tidak cukup. */
    private function kurangiSaldo(int $pelangganId, int $nominal): ?int
    {
        $this->dompet($pelangganId);

        $diubah = DB::table('dompet_me_pay')
            ->where('pelanggan_id', $pelangganId)
            ->where('saldo', '>=', $nominal)
            ->decrement('saldo', $nominal, ['updated_at' => now()]);

        if ($diubah === 0) {
            return null;
        }

        return (int) DB::table('dompet_me_pay')->where('pelanggan_id', $pelangganId)->value('saldo');
    }

    // ----------------------------------------------------------------- top up

    /**
     * Buat tagihan top up. $metode: 'qris' atau 'va' (wajib $bank untuk 'va').
     *
     * @throws MePayException bila masukan tidak valid atau gateway bermasalah
     */
    public function buatTopup(Pelanggan $pelanggan, int $nominal, string $metode, ?string $bank = null): TransaksiMePay
    {
        if ($nominal < self::MIN_TOPUP || $nominal > self::MAKS_TOPUP) {
            throw new MePayException(sprintf(
                'Nominal top up harus antara Rp %s dan Rp %s.',
                number_format(self::MIN_TOPUP, 0, ',', '.'),
                number_format(self::MAKS_TOPUP, 0, ',', '.'),
            ));
        }

        if (! in_array($metode, ['qris', 'va'], true)) {
            throw new MePayException('Metode top up hanya QRIS atau Virtual Account.');
        }

        $bank = $bank !== null ? strtolower($bank) : null;
        if ($metode === 'va' && ! array_key_exists((string) $bank, self::BANK_VA)) {
            throw new MePayException('Pilih bank Virtual Account yang tersedia (BCA, BNI, atau BRI).');
        }

        $saldo = $this->saldo($pelanggan->id);
        if ($saldo + $nominal > self::MAKS_SALDO) {
            throw new MePayException(sprintf(
                'Saldo ME Pay maksimal Rp %s. Saldo Anda saat ini Rp %s.',
                number_format(self::MAKS_SALDO, 0, ',', '.'),
                number_format($saldo, 0, ',', '.'),
            ));
        }

        $this->tandaiKedaluwarsa($pelanggan->id);

        $kodeMetode = $metode === 'qris' ? 'qris' : 'va_'.$bank;

        // Tagihan identik yang masih berlaku dipakai ulang (klik ganda / buka ulang halaman).
        $aktif = TransaksiMePay::where('pelanggan_id', $pelanggan->id)
            ->where('jenis', TransaksiMePay::JENIS_TOPUP)
            ->where('status', TransaksiMePay::STATUS_MENUNGGU)
            ->where('kedaluwarsa_pada', '>', now())
            ->orderByDesc('id')
            ->get();

        $sama = $aktif->first(fn (TransaksiMePay $t) => $t->nominal === $nominal && $t->metode === $kodeMetode);
        if ($sama) {
            return $sama;
        }

        if ($aktif->count() >= self::MAKS_TOPUP_MENUNGGU) {
            throw new MePayException('Terlalu banyak top up yang belum dibayar. Selesaikan atau tunggu hingga kedaluwarsa.');
        }

        $referensi = self::PREFIX_TOPUP.date('Ymd').'-'.strtoupper(Str::random(8));
        $menit = $metode === 'qris' ? self::MENIT_QRIS : self::MENIT_VA;

        $trx = TransaksiMePay::create([
            'pelanggan_id' => $pelanggan->id,
            'jenis' => TransaksiMePay::JENIS_TOPUP,
            'arah' => 'masuk',
            'status' => TransaksiMePay::STATUS_MENUNGGU,
            'nominal' => $nominal,
            'referensi' => $referensi,
            'metode' => $kodeMetode,
            'keterangan' => 'Top up ME Pay via '.($metode === 'qris' ? 'QRIS' : 'Virtual Account '.self::BANK_VA[$bank]),
            'kedaluwarsa_pada' => now()->addMinutes($menit),
        ]);

        $params = [
            'order_id' => $referensi,
            'gross_amount' => $nominal,
            'customer_name' => $pelanggan->nama ?: 'Pelanggan',
            'customer_email' => $pelanggan->email ?: 'customer@example.com',
            'customer_phone' => (string) ($pelanggan->telepon ?? ''),
            'expiry_menit' => $menit,
            'item_details' => [
                ['id' => 'TOPUP', 'price' => $nominal, 'quantity' => 1, 'name' => 'Top Up ME Pay'],
            ],
        ];

        try {
            if ($metode === 'qris') {
                $hasil = $this->midtrans->generateQrisTransaction($params);
                if (empty($hasil['qr_url']) && empty($hasil['qr_string'])) {
                    throw new \RuntimeException('Midtrans tidak mengembalikan kode QRIS.');
                }
                $payload = [
                    'transaction_id' => $hasil['transaction_id'] ?? null,
                    'qr_url' => $hasil['qr_url'] ?? null,
                    'qr_string' => $hasil['qr_string'] ?? null,
                ];
            } else {
                $hasil = $this->midtrans->generateVaTransaction($params, $bank);
                if (empty($hasil['va_number'])) {
                    throw new \RuntimeException('Midtrans tidak mengembalikan nomor Virtual Account.');
                }
                $payload = [
                    'transaction_id' => $hasil['transaction_id'] ?? null,
                    'va_number' => $hasil['va_number'],
                    'bank' => strtoupper((string) ($hasil['bank'] ?? $bank)),
                ];
            }
        } catch (\Throwable $e) {
            report($e);
            $trx->update([
                'status' => TransaksiMePay::STATUS_GAGAL,
                'keterangan' => 'Gagal membuat tagihan top up',
            ]);

            throw new MePayException('Layanan pembayaran sedang bermasalah. Coba lagi beberapa saat lagi.', 503);
        }

        $trx->update(['payload' => $payload]);

        return $trx->fresh();
    }

    /**
     * Terapkan status transaksi dari Midtrans (webhook ATAU polling) ke top up.
     * Idempoten: top up yang sudah berhasil tidak pernah dikredit ulang.
     * Pembayaran yang masuk terlambat (setelah ditandai kedaluwarsa/gagal) tetap dikredit,
     * karena uang pelanggan sudah diterima Midtrans.
     */
    public function terapkanStatusMidtrans(
        string $referensi,
        string $statusTransaksi,
        ?string $statusFraud = null,
        ?int $grossAmount = null,
    ): ?TransaksiMePay {
        return DB::transaction(function () use ($referensi, $statusTransaksi, $statusFraud, $grossAmount) {
            $trx = TransaksiMePay::where('referensi', $referensi)
                ->where('jenis', TransaksiMePay::JENIS_TOPUP)
                ->lockForUpdate()
                ->first();

            if (! $trx || $trx->status === TransaksiMePay::STATUS_BERHASIL) {
                return $trx;
            }

            $berhasil = $statusTransaksi === 'settlement'
                || ($statusTransaksi === 'capture' && (empty($statusFraud) || $statusFraud === 'accept'));

            if ($berhasil) {
                if ($grossAmount !== null && $grossAmount !== $trx->nominal) {
                    Log::warning('ME Pay: nominal pembayaran tidak cocok dengan tagihan, saldo tidak dikredit', [
                        'referensi' => $referensi,
                        'nominal_tagihan' => $trx->nominal,
                        'nominal_dibayar' => $grossAmount,
                    ]);

                    return $trx;
                }

                $saldoBaru = $this->tambahSaldo($trx->pelanggan_id, $trx->nominal);
                $trx->update([
                    'status' => TransaksiMePay::STATUS_BERHASIL,
                    'saldo_sesudah' => $saldoBaru,
                ]);

                $this->kabariTopupBerhasil($trx);
            } elseif (in_array($statusTransaksi, ['deny', 'cancel', 'failure'], true)) {
                $trx->update(['status' => TransaksiMePay::STATUS_GAGAL]);
            } elseif ($statusTransaksi === 'expire') {
                $trx->update(['status' => TransaksiMePay::STATUS_KEDALUWARSA]);
            }

            return $trx;
        });
    }

    /** Tanya Midtrans untuk top up yang belum berhasil (dipakai polling aplikasi). */
    public function sinkronkanTopup(TransaksiMePay $trx): TransaksiMePay
    {
        if ($trx->jenis !== TransaksiMePay::JENIS_TOPUP
            || ! in_array($trx->status, [TransaksiMePay::STATUS_MENUNGGU, TransaksiMePay::STATUS_KEDALUWARSA], true)) {
            return $trx;
        }

        $detail = $this->midtrans->getTransactionDetail($trx->referensi);
        if (! $detail || empty($detail['transaction_status'])) {
            return $trx;
        }

        $gross = isset($detail['gross_amount']) ? (int) round((float) $detail['gross_amount']) : null;

        return $this->terapkanStatusMidtrans(
            $trx->referensi,
            (string) $detail['transaction_status'],
            $detail['fraud_status'] ?? null,
            $gross,
        ) ?? $trx;
    }

    /** Top up yang melewati batas waktu ditandai kedaluwarsa (masih bisa dikredit bila bayar terlambat). */
    public function tandaiKedaluwarsa(int $pelangganId): void
    {
        TransaksiMePay::where('pelanggan_id', $pelangganId)
            ->where('jenis', TransaksiMePay::JENIS_TOPUP)
            ->where('status', TransaksiMePay::STATUS_MENUNGGU)
            ->where('kedaluwarsa_pada', '<', now()->subMinutes(2))
            ->update(['status' => TransaksiMePay::STATUS_KEDALUWARSA]);
    }

    private function kabariTopupBerhasil(TransaksiMePay $trx): void
    {
        LayananFcm::kirimSetelahRespons(
            [$trx->pelanggan_id],
            'Top up ME Pay berhasil',
            'Saldo bertambah Rp '.number_format($trx->nominal, 0, ',', '.'),
            ['tipe' => 'me_pay', 'referensi' => (string) $trx->referensi],
            'status_pesanan_me',
        );
    }

    // --------------------------------------------------------------- checkout

    /**
     * Debit saldo untuk membayar pesanan. HARUS dipanggil di dalam DB::transaction yang sama
     * dengan pembuatan pesanan, supaya saldo tidak terpotong bila pesanan gagal dibuat.
     *
     * @throws KonflikCheckoutException bila saldo tidak cukup
     */
    public function bayarPesanan(Pesanan $pesanan): TransaksiMePay
    {
        $saldoBaru = $this->kurangiSaldo($pesanan->pelanggan_id, (int) $pesanan->total);

        if ($saldoBaru === null) {
            $saldo = $this->saldo($pesanan->pelanggan_id);

            throw new KonflikCheckoutException(sprintf(
                'Saldo ME Pay tidak mencukupi. Saldo Anda Rp %s, total pesanan Rp %s. Silakan top up terlebih dahulu.',
                number_format($saldo, 0, ',', '.'),
                number_format((int) $pesanan->total, 0, ',', '.'),
            ));
        }

        return TransaksiMePay::create([
            'pelanggan_id' => $pesanan->pelanggan_id,
            'pesanan_id' => $pesanan->id,
            'jenis' => TransaksiMePay::JENIS_PEMBAYARAN,
            'arah' => 'keluar',
            'status' => TransaksiMePay::STATUS_BERHASIL,
            'nominal' => (int) $pesanan->total,
            'saldo_sesudah' => $saldoBaru,
            'referensi' => $pesanan->nomor_pesanan,
            'metode' => 'me_pay',
            'keterangan' => 'Pembayaran pesanan #'.$pesanan->nomor_pesanan,
        ]);
    }

    /**
     * Penyesuaian saldo manual oleh admin (mis. ada kendala top up / refund).
     * $arah: 'masuk' (tambah) atau 'keluar' (kurangi). Saldo tidak pernah bisa minus.
     * Setiap penyesuaian tercatat di buku besar beserta alasan dan nama admin.
     *
     * @throws MePayException
     */
    public function aturSaldoAdmin(
        Pelanggan $pelanggan,
        string $arah,
        int $nominal,
        string $alasan,
        ?int $adminId = null,
        ?string $adminNama = null,
    ): TransaksiMePay {
        $alasan = trim($alasan);

        if (! in_array($arah, ['masuk', 'keluar'], true)) {
            throw new MePayException('Arah penyesuaian harus tambah atau kurangi saldo.');
        }
        if ($nominal < 1 || $nominal > self::MAKS_SALDO) {
            throw new MePayException('Nominal penyesuaian harus antara Rp 1 dan Rp '.number_format(self::MAKS_SALDO, 0, ',', '.').'.');
        }
        if ($alasan === '') {
            throw new MePayException('Alasan penyesuaian wajib diisi.');
        }

        $trx = DB::transaction(function () use ($pelanggan, $arah, $nominal, $alasan, $adminId, $adminNama) {
            if ($arah === 'masuk') {
                $saldoBaru = $this->tambahSaldo($pelanggan->id, $nominal);
            } else {
                $saldoBaru = $this->kurangiSaldo($pelanggan->id, $nominal);
                if ($saldoBaru === null) {
                    throw new MePayException(sprintf(
                        'Saldo tidak cukup untuk dikurangi. Saldo saat ini Rp %s.',
                        number_format($this->saldo($pelanggan->id), 0, ',', '.'),
                    ));
                }
            }

            return TransaksiMePay::create([
                'pelanggan_id' => $pelanggan->id,
                'jenis' => TransaksiMePay::JENIS_PENYESUAIAN,
                'arah' => $arah,
                'status' => TransaksiMePay::STATUS_BERHASIL,
                'nominal' => $nominal,
                'saldo_sesudah' => $saldoBaru,
                'referensi' => 'ADJ-'.date('Ymd').'-'.strtoupper(Str::random(8)),
                'metode' => 'admin',
                'keterangan' => 'Penyesuaian saldo oleh admin: '.Str::limit($alasan, 150, ''),
                'payload' => ['admin_id' => $adminId, 'admin_nama' => $adminNama, 'alasan' => $alasan],
            ]);
        });

        Log::info('ME Pay: saldo disesuaikan admin', [
            'pelanggan_id' => $pelanggan->id,
            'arah' => $arah,
            'nominal' => $nominal,
            'admin_id' => $adminId,
            'referensi' => $trx->referensi,
        ]);

        LayananFcm::kirimSetelahRespons(
            [$pelanggan->id],
            'Saldo ME Pay disesuaikan',
            ($arah === 'masuk' ? 'Saldo bertambah Rp ' : 'Saldo berkurang Rp ').number_format($nominal, 0, ',', '.'),
            ['tipe' => 'me_pay', 'referensi' => (string) $trx->referensi],
            'status_pesanan_me',
        );

        return $trx;
    }

    /** Kembalikan saldo untuk pesanan ME Pay yang dibatalkan. Idempoten. */
    public function refundPesanan(Pesanan $pesanan): ?TransaksiMePay
    {
        return DB::transaction(function () use ($pesanan) {
            $bayar = TransaksiMePay::where('referensi', $pesanan->nomor_pesanan)
                ->where('jenis', TransaksiMePay::JENIS_PEMBAYARAN)
                ->where('status', TransaksiMePay::STATUS_BERHASIL)
                ->lockForUpdate()
                ->first();

            if (! $bayar) {
                return null;
            }

            $referensiRefund = 'REFUND-'.$pesanan->nomor_pesanan;
            if (TransaksiMePay::where('referensi', $referensiRefund)->exists()) {
                return null;
            }

            $saldoBaru = $this->tambahSaldo($bayar->pelanggan_id, $bayar->nominal);

            return TransaksiMePay::create([
                'pelanggan_id' => $bayar->pelanggan_id,
                'pesanan_id' => $pesanan->id,
                'jenis' => TransaksiMePay::JENIS_REFUND,
                'arah' => 'masuk',
                'status' => TransaksiMePay::STATUS_BERHASIL,
                'nominal' => $bayar->nominal,
                'saldo_sesudah' => $saldoBaru,
                'referensi' => $referensiRefund,
                'metode' => 'me_pay',
                'keterangan' => 'Pengembalian dana pesanan #'.$pesanan->nomor_pesanan.' (dibatalkan)',
            ]);
        });
    }
}
