<?php

namespace App\Services;

use App\Models\PerangkatFcm;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Kirim push notification lewat Firebase Cloud Messaging (HTTP v1).
 *
 * Tanpa dependensi tambahan: token OAuth dibuat dari service account (JWT RS256).
 * Kredensial dibaca dari FCM_CREDENTIALS_BASE64 (isi JSON, base64) atau
 * FCM_CREDENTIALS (path file). Bila keduanya kosong, layanan ini nonaktif dan
 * semua pemanggilan diabaikan dengan aman.
 */
class LayananFcm
{
    private const CACHE_TOKEN = 'fcm_access_token';

    public static function aktif(): bool
    {
        return self::kredensial() !== null;
    }

    /** @return array{project_id:string,client_email:string,private_key:string}|null */
    private static function kredensial(): ?array
    {
        $json = null;
        if ($b64 = config('services.fcm.credentials_base64')) {
            $json = base64_decode($b64, true) ?: null;
        } elseif (($path = config('services.fcm.credentials')) && is_file($path)) {
            $json = file_get_contents($path) ?: null;
        }
        if (!$json) {
            return null;
        }
        $data = json_decode($json, true);
        if (!is_array($data) || empty($data['project_id']) || empty($data['client_email']) || empty($data['private_key'])) {
            return null;
        }

        return $data;
    }

    private static function base64Url(string $s): string
    {
        return rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
    }

    private static function tokenAkses(array $kred): ?string
    {
        return Cache::remember(self::CACHE_TOKEN, 3000, function () use ($kred) {
            $sekarang = time();
            $header = self::base64Url(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
            $klaim = self::base64Url(json_encode([
                'iss' => $kred['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $sekarang,
                'exp' => $sekarang + 3600,
            ]));
            $tandatangan = '';
            if (!openssl_sign("$header.$klaim", $tandatangan, $kred['private_key'], OPENSSL_ALGO_SHA256)) {
                return null;
            }
            $respon = Http::asForm()->timeout(5)->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => "$header.$klaim." . self::base64Url($tandatangan),
            ]);

            return $respon->successful() ? $respon->json('access_token') : null;
        });
    }

    /**
     * Kirim ke semua perangkat milik para pelanggan.
     *
     * @param  int[]  $pelangganIds
     * @param  array<string,string>  $data  nilai harus string (aturan FCM)
     */
    public static function kirimKePelanggan(array $pelangganIds, ?string $judul, ?string $isi, array $data = [], string $kanal = 'chat_me'): void
    {
        if (!$pelangganIds || !($kred = self::kredensial())) {
            return;
        }

        try {
            $akses = self::tokenAkses($kred);
            if (!$akses) {
                Cache::forget(self::CACHE_TOKEN);
                Log::warning('FCM: gagal mendapat access token.');

                return;
            }

            $url = "https://fcm.googleapis.com/v1/projects/{$kred['project_id']}/messages:send";
            foreach (PerangkatFcm::whereIn('pelanggan_id', $pelangganIds)->get() as $perangkat) {
                $pesan = [
                    'token' => $perangkat->token,
                    'data' => array_map('strval', $data),
                    'android' => ['priority' => 'HIGH'],
                ];
                if ($judul !== null) { // null = push senyap (hanya data) untuk menyegarkan layar
                    $pesan['notification'] = ['title' => $judul, 'body' => (string) $isi];
                    $pesan['android']['notification'] = ['channel_id' => $kanal];
                }
                $respon = Http::withToken($akses)->timeout(5)->post($url, ['message' => $pesan]);

                if ($respon->status() === 404 || str_contains((string) $respon->body(), 'UNREGISTERED')) {
                    $perangkat->delete(); // token sudah tidak berlaku (aplikasi dihapus)
                } elseif ($respon->status() === 401) {
                    Cache::forget(self::CACHE_TOKEN);
                } elseif (!$respon->successful()) {
                    Log::warning('FCM: kirim gagal', ['status' => $respon->status(), 'body' => $respon->body()]);
                }
            }
        } catch (\Throwable $e) {
            // Push hanya pelengkap; kegagalannya tidak boleh menggagalkan chat.
            Log::warning('FCM: ' . $e->getMessage());
        }
    }

    /** Jalankan setelah respons API dikirim agar tidak memperlambat pengirim. */
    public static function kirimSetelahRespons(array $pelangganIds, ?string $judul, ?string $isi, array $data = [], string $kanal = 'chat_me'): void
    {
        if (!self::aktif()) {
            return;
        }
        dispatch(fn () => self::kirimKePelanggan($pelangganIds, $judul, $isi, $data, $kanal))->afterResponse();
    }
}
