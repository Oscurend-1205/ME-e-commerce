<?php

namespace App\Http\Controllers\Api;

use App\Support\Media;
use App\Http\Controllers\Controller;
use App\Models\Pelanggan;
use App\Models\ResetPasswordPelanggan;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use OpenApi\Attributes as OA;

class AuthController extends Controller
{
    use ApiResponse;

    /**
     * POST /api/auth/register — Daftar akun pelanggan baru.
     */
    #[OA\Post(
        path: '/auth/register',
        summary: 'Daftar akun pelanggan baru',
        tags: ['Auth'],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['nama', 'email', 'password'],
                properties: [
                    new OA\Property(property: 'nama', type: 'string', example: 'Budi Santoso'),
                    new OA\Property(property: 'email', type: 'string', format: 'email', example: 'budi@example.com'),
                    new OA\Property(property: 'password', type: 'string', example: 'rahasia123'),
                    new OA\Property(property: 'no_telp', type: 'string', example: '08123456789'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 201, description: 'Pendaftaran berhasil'),
            new OA\Response(response: 422, description: 'Validasi gagal'),
        ]
    )]
    public function register(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:pelanggan,email',
            'password' => 'required|string|min:6|max:255',
            'no_telp' => 'nullable|string|max:20',
        ], [
            'nama.required' => 'Nama lengkap wajib diisi.',
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'email.unique' => 'Email ini sudah terdaftar. Silakan gunakan email lain atau login.',
            'password.required' => 'Password wajib diisi.',
            'password.min' => 'Password minimal 6 karakter.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi pendaftaran gagal.', 422, $validator->errors());
        }

        $pelanggan = Pelanggan::create([
            'nama' => $request->input('nama'),
            'email' => $request->input('email'),
            'password' => $request->input('password'), // auto-hashed via cast
            'no_telp' => $request->input('no_telp'),
        ]);

        $token = $pelanggan->buatTokenBaru();

        return $this->sukses(
            $this->formatPelangganDenganToken($pelanggan, $token),
            'Pendaftaran berhasil. Selamat datang di ME Atelier!',
            201
        );
    }

    /**
     * POST /api/auth/login — Masuk dengan email & password.
     */
    #[OA\Post(
        path: '/auth/login',
        summary: 'Login pelanggan dengan email & password',
        tags: ['Auth'],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['email', 'password'],
                properties: [
                    new OA\Property(property: 'email', type: 'string', format: 'email', example: 'budi@example.com'),
                    new OA\Property(property: 'password', type: 'string', example: 'rahasia123'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Login berhasil, mengembalikan api_token'),
            new OA\Response(response: 401, description: 'Email atau password salah'),
        ]
    )]
    public function login(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required|string',
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'password.required' => 'Password wajib diisi.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi login gagal.', 422, $validator->errors());
        }

        $pelanggan = Pelanggan::where('email', $request->input('email'))
            ->whereNull('dihapus_pada')
            ->first();

        if (!$pelanggan || empty($pelanggan->password) || !Hash::check($request->input('password'), $pelanggan->password)) {
            return $this->gagal('Email atau password salah.', 401);
        }

        // Generate token baru setiap login (token lama otomatis tidak berlaku)
        $token = $pelanggan->buatTokenBaru();

        return $this->sukses(
            $this->formatPelangganDenganToken($pelanggan, $token),
            'Login berhasil. Selamat datang kembali!',
            200
        );
    }

    /**
     * POST /api/auth/google — Masuk atau daftar otomatis menggunakan Google ID Token.
     */
    #[OA\Post(
        path: '/auth/google',
        summary: 'Login atau daftar otomatis dengan Google ID Token',
        tags: ['Auth'],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['id_token'],
                properties: [
                    new OA\Property(property: 'id_token', type: 'string', example: 'eyJhbGciOiJSUzI1NiIs...'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Login Google berhasil'),
            new OA\Response(response: 401, description: 'Token Google tidak valid atau kedaluwarsa'),
            new OA\Response(response: 422, description: 'Validasi gagal'),
            new OA\Response(response: 503, description: 'Gagal menghubungi layanan verifikasi Google'),
        ]
    )]
    public function loginGoogle(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'id_token' => 'required|string',
        ], [
            'id_token.required' => 'Token Google wajib disertakan.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi login Google gagal.', 422, $validator->errors());
        }

        try {
            $googleRes = Http::timeout(10)->get('https://oauth2.googleapis.com/tokeninfo', [
                'id_token' => $request->input('id_token'),
            ]);
        } catch (\Throwable) {
            return $this->gagal('Gagal menghubungi layanan verifikasi Google.', 503);
        }

        if (!$googleRes->successful()) {
            return $this->gagal('Token Google tidak valid atau kedaluwarsa.', 401);
        }

        $payload = $googleRes->json();
        $email = is_array($payload) ? ($payload['email'] ?? null) : null;
        if (empty($email)) {
            return $this->gagal('Email tidak ditemukan pada akun Google.', 422);
        }

        $pelanggan = Pelanggan::where('email', $email)
            ->whereNull('dihapus_pada')
            ->first();

        $isBaru = false;
        if (!$pelanggan) {
            $isBaru = true;
            $pelanggan = Pelanggan::create([
                'nama' => (string) ($payload['name'] ?? explode('@', (string) $email)[0]),
                'email' => $email,
                'password' => Hash::make(Str::random(32)),
                'foto' => $payload['picture'] ?? null,
            ]);
        } elseif (empty($pelanggan->foto) && !empty($payload['picture'])) {
            $pelanggan->update(['foto' => $payload['picture']]);
        }

        $token = $pelanggan->buatTokenBaru();
        $data = $this->formatPelangganDenganToken($pelanggan, $token);
        $data['pelanggan_baru'] = $isBaru || empty($pelanggan->no_telp);

        return $this->sukses(
            $data,
            'Login Google berhasil. Selamat datang!',
            200
        );
    }

    /**
     * PUT /api/auth/profil — Lengkapi/perbarui nama lengkap & nomor telepon (email tetap).
     */
    #[OA\Put(
        path: '/auth/profil',
        summary: 'Perbarui nama lengkap dan nomor telepon pelanggan',
        tags: ['Auth'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['nama', 'no_telp'],
                properties: [
                    new OA\Property(property: 'nama', type: 'string', example: 'Budi Santoso'),
                    new OA\Property(property: 'no_telp', type: 'string', example: '081234567890'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Profil berhasil diperbarui'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Validasi gagal'),
        ]
    )]
    public function updateProfil(Request $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        $validator = Validator::make($request->all(), [
            'nama' => 'required|string|max:255',
            'no_telp' => 'required|string|max:20',
        ], [
            'nama.required' => 'Nama lengkap wajib diisi.',
            'no_telp.required' => 'Nomor telepon wajib diisi.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi profil gagal.', 422, $validator->errors());
        }

        $pelanggan->update([
            'nama' => $request->input('nama'),
            'no_telp' => $request->input('no_telp'),
        ]);

        return $this->sukses(
            $this->formatPelanggan($pelanggan->fresh()),
            'Profil berhasil diperbarui.',
            200
        );
    }

    /**
     * POST /api/auth/foto — Unggah dan perbarui foto profil pelanggan.
     */
    #[OA\Post(
        path: '/auth/foto',
        summary: 'Unggah dan perbarui foto profil pelanggan',
        tags: ['Auth'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\MediaType(
                mediaType: 'multipart/form-data',
                schema: new OA\Schema(
                    required: ['foto'],
                    properties: [
                        new OA\Property(property: 'foto', type: 'string', format: 'binary', description: 'File gambar JPG/PNG/WEBP maksimal 5 MB'),
                    ]
                )
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Foto profil berhasil diperbarui'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 422, description: 'Validasi foto gagal'),
        ]
    )]
    public function updateFoto(Request $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        $validator = Validator::make($request->all(), [
            'foto' => 'required|image|max:5120',
        ], [
            'foto.required' => 'File foto wajib dipilih.',
            'foto.image' => 'File harus berupa gambar (JPG/PNG/WEBP).',
            'foto.max' => 'Ukuran foto maksimal 5 MB.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi foto gagal.', 422, $validator->errors());
        }

        $path = $request->file('foto')->store('profil', Media::disk());
        $pelanggan->update(['foto' => Media::fotoProfil($path)]);

        return $this->sukses(
            $this->formatPelanggan($pelanggan->fresh()),
            'Foto profil berhasil diperbarui.',
            200
        );
    }

    /**
     * POST /api/auth/logout — Keluar & hapus token.
     */
    #[OA\Post(
        path: '/auth/logout',
        summary: 'Logout pelanggan dan cabut api_token aktif',
        tags: ['Auth'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Berhasil keluar dari akun'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function logout(Request $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        $pelanggan?->cabutToken();

        return $this->sukses(null, 'Anda telah keluar dari akun.', 200);
    }

    /**
     * GET /api/auth/me — Ambil data pelanggan yang sedang login.
     */
    #[OA\Get(
        path: '/auth/me',
        summary: 'Ambil profil pelanggan yang sedang login',
        tags: ['Auth'],
        security: [['bearerAuth' => []]],
        responses: [
            new OA\Response(response: 200, description: 'Data profil berhasil diambil'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
        ]
    )]
    public function me(Request $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        return $this->sukses(
            $this->formatPelanggan($pelanggan),
            'Data profil berhasil diambil.',
            200
        );
    }

    /**
     * DELETE /api/auth/akun — Hapus akun milik sendiri (wajib konfirmasi password).
     * Data pribadi dianonimkan; riwayat pesanan disimpan sebagai bukti transaksi.
     */
    #[OA\Delete(
        path: '/auth/akun',
        summary: 'Hapus akun pelanggan (wajib konfirmasi password)',
        tags: ['Auth'],
        security: [['bearerAuth' => []]],
        requestBody: new OA\RequestBody(
            required: true,
            content: new OA\JsonContent(
                required: ['password'],
                properties: [
                    new OA\Property(property: 'password', type: 'string', example: 'rahasia123'),
                ]
            )
        ),
        responses: [
            new OA\Response(response: 200, description: 'Akun berhasil dihapus'),
            new OA\Response(response: 401, description: 'Tidak terautentikasi'),
            new OA\Response(response: 409, description: 'Masih ada pesanan aktif'),
            new OA\Response(response: 422, description: 'Password salah atau validasi gagal'),
        ]
    )]
    public function hapusAkun(Request $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        $validator = Validator::make($request->all(), [
            'password' => 'required|string',
        ], [
            'password.required' => 'Password wajib diisi untuk menghapus akun.',
        ]);

        if ($validator->fails()) {
            return $this->gagal('Validasi hapus akun gagal.', 422, $validator->errors());
        }

        if (empty($pelanggan->password) || !Hash::check($request->input('password'), $pelanggan->password)) {
            return $this->gagal('Password salah. Akun tidak dihapus.', 422);
        }

        $statusAktif = ['menunggu_pembayaran', 'menunggu_verifikasi', 'menunggu_konfirmasi', 'dibayar', 'diproses', 'dikirim'];
        $jumlahAktif = $pelanggan->pesanan()->whereIn('status', $statusAktif)->count();

        if ($jumlahAktif > 0) {
            return $this->gagal(
                "Akun belum dapat dihapus karena masih ada {$jumlahAktif} pesanan yang berjalan. Selesaikan atau batalkan pesanan tersebut terlebih dahulu.",
                409
            );
        }

        DB::transaction(function () use ($pelanggan) {
            $pelanggan->keranjang()->delete();
            ResetPasswordPelanggan::where('pelanggan_id', $pelanggan->id)->delete();

            $pelanggan->forceFill([
                'nama' => 'Akun Dihapus',
                'email' => 'dihapus-' . $pelanggan->id . '-' . Str::lower(Str::random(8)) . '@akun-dihapus.invalid',
                'password' => Str::random(64),
                'no_telp' => null,
                'foto' => null,
                'api_token' => null,
                'api_token_kedaluwarsa' => null,
                'dihapus_pada' => now(),
            ])->save();
        });

        return $this->sukses(null, 'Akun Anda telah dihapus. Terima kasih telah berbelanja di ME.', 200);
    }

    /**
     * Format data pelanggan + token untuk respons register/login.
     */
    protected function formatPelangganDenganToken(Pelanggan $pelanggan, string $token): array
    {
        return array_merge($this->formatPelanggan($pelanggan), [
            'token' => $token,
            'token_kedaluwarsa' => $pelanggan->api_token_kedaluwarsa?->toIso8601String(),
        ]);
    }

    /**
     * Format data dasar pelanggan (tanpa field sensitif).
     */
    protected function formatPelanggan(Pelanggan $pelanggan): array
    {
        return [
            'id' => $pelanggan->id,
            'kode_profil' => $pelanggan->kode_profil,
            'nama' => $pelanggan->nama,
            'email' => $pelanggan->email,
            'no_telp' => $pelanggan->no_telp,
            'foto' => $pelanggan->foto,
            'created_at' => $pelanggan->created_at?->toIso8601String(),
        ];
    }
}
