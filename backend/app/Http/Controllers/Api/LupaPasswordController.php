<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\KodeResetPasswordMail;
use App\Models\Pelanggan;
use App\Models\ResetPasswordPelanggan;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Validator;
use OpenApi\Attributes as OA;
use Throwable;

class LupaPasswordController extends Controller
{
    use ApiResponse;

    private const PESAN_KODE_TERKIRIM = 'Jika email terdaftar, kode reset password telah dikirim. Periksa kotak masuk atau folder spam Anda.';

    private const PESAN_KODE_SALAH = 'Kode reset tidak valid atau sudah kedaluwarsa. Silakan minta kode baru.';

    /**
     * POST /api/auth/lupa-password — Kirim kode OTP 6 digit ke email pelanggan.
     * Balasan selalu sama, terdaftar atau tidak, agar email pelanggan tidak bisa ditebak.
     */
    #[OA\Post(
        path: '/auth/lupa-password',
        summary: 'Kirim kode OTP 6 digit untuk reset password ke email',
        tags: ['Auth'],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['email'],
                properties: [
                    new OA\Property(property: 'email', type: 'string', format: 'email', example: 'budi@example.com'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Permintaan diproses (balasan seragam untuk keamanan)'),
            new OA\Response(response: 422, description: 'Validasi email gagal'),
        ]
    )]
    public function kirimKode(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email|max:255',
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi lupa password gagal.', 422, $validator->errors());
        }

        $pelanggan = Pelanggan::where('email', $request->input('email'))
            ->whereNull('dihapus_pada')
            ->first();

        if ($pelanggan) {
            $kode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

            ResetPasswordPelanggan::updateOrCreate(
                ['pelanggan_id' => $pelanggan->id],
                [
                    'kode_hash' => Hash::make($kode),
                    'kedaluwarsa' => now()->addMinutes(ResetPasswordPelanggan::MASA_BERLAKU_MENIT),
                    'percobaan' => 0,
                ]
            );

            try {
                Mail::to($pelanggan->email)->send(new KodeResetPasswordMail(
                    nama: $pelanggan->nama,
                    kode: $kode,
                    masaBerlakuMenit: ResetPasswordPelanggan::MASA_BERLAKU_MENIT,
                ));
            } catch (Throwable $e) {
                // Jangan bocorkan ke klien bahwa email ini terdaftar; cukup catat untuk admin.
                Log::error('Gagal mengirim email kode reset password', [
                    'pelanggan_id' => $pelanggan->id,
                    'galat' => $e->getMessage(),
                ]);
            }
        }

        return $this->sukses(null, self::PESAN_KODE_TERKIRIM, 200);
    }

    /**
     * POST /api/auth/reset-password — Verifikasi kode lalu ganti password.
     * Semua sesi login lama dicabut setelah berhasil.
     */
    #[OA\Post(
        path: '/auth/reset-password',
        summary: 'Verifikasi kode OTP dan ganti password baru',
        tags: ['Auth'],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['email', 'kode', 'password', 'password_confirmation'],
                properties: [
                    new OA\Property(property: 'email', type: 'string', format: 'email', example: 'budi@example.com'),
                    new OA\Property(property: 'kode', type: 'string', example: '123456'),
                    new OA\Property(property: 'password', type: 'string', example: 'passwordbaru123'),
                    new OA\Property(property: 'password_confirmation', type: 'string', example: 'passwordbaru123'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Password berhasil diubah'),
            new OA\Response(response: 422, description: 'Kode salah, kedaluwarsa, atau validasi gagal'),
        ]
    )]
    public function reset(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email|max:255',
            'kode' => 'required|digits:6',
            'password' => 'required|string|min:8|max:255|confirmed',
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'kode.required' => 'Kode reset wajib diisi.',
            'kode.digits' => 'Kode reset terdiri dari 6 angka.',
            'password.required' => 'Password baru wajib diisi.',
            'password.min' => 'Password baru minimal 8 karakter.',
            'password.confirmed' => 'Konfirmasi password tidak cocok.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi reset password gagal.', 422, $validator->errors());
        }

        $pelanggan = Pelanggan::where('email', $request->input('email'))
            ->whereNull('dihapus_pada')
            ->first();
        $reset = $pelanggan
            ? ResetPasswordPelanggan::where('pelanggan_id', $pelanggan->id)->first()
            : null;

        if (!$reset || !$reset->masihBerlaku()) {
            $reset?->delete();

            return $this->gagal(self::PESAN_KODE_SALAH, 422);
        }

        if (!Hash::check($request->input('kode'), $reset->kode_hash)) {
            $reset->increment('percobaan');
            $sisa = ResetPasswordPelanggan::MAKS_PERCOBAAN - $reset->percobaan;

            if ($sisa <= 0) {
                $reset->delete();

                return $this->gagal('Kode salah terlalu banyak kali. Silakan minta kode baru.', 422);
            }

            return $this->gagal("Kode reset salah. Sisa percobaan: {$sisa}.", 422);
        }

        DB::transaction(function () use ($pelanggan, $reset, $request) {
            $pelanggan->password = $request->input('password'); // auto-hashed via cast
            $pelanggan->cabutToken(); // menyimpan password sekaligus mencabut sesi lama
            $reset->delete();
        });

        return $this->sukses(null, 'Password berhasil diubah. Silakan login dengan password baru.', 200);
    }
}
