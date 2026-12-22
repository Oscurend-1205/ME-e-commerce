<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Middleware\TrustProxies;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Str;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        $this->aturProxyDanHttps();
        $this->aturPembatasLaju();
    }

    /**
     * Di belakang load balancer, percayai IP proxy yang terdaftar agar IP klien asli
     * (untuk rate limit & log) dan skema HTTPS terbaca benar.
     */
    protected function aturProxyDanHttps(): void
    {
        $proxy = trim((string) config('keamanan.proxy_terpercaya'));
        if ($proxy !== '') {
            TrustProxies::at($proxy === '*' ? '*' : array_map('trim', explode(',', $proxy)));
        }

        if ($this->app->isProduction() && str_starts_with((string) config('app.url'), 'https://')) {
            URL::forceScheme('https');
        }
    }

    protected function aturPembatasLaju(): void
    {
        // Login: 5 percobaan/menit per kombinasi email + IP, dan 20/menit per IP.
        RateLimiter::for('masuk', function (Request $request) {
            $email = Str::lower((string) $request->input('email'));

            return [
                Limit::perMinute(5)->by('masuk:' . $email . '|' . $request->ip()),
                Limit::perMinute(20)->by('masuk-ip:' . $request->ip()),
            ];
        });

        // Lupa password: 3 email/10 menit per alamat email, 10/jam per IP (cegah spam email).
        RateLimiter::for('lupa-password', function (Request $request) {
            $email = Str::lower((string) $request->input('email'));

            return [
                Limit::perMinutes(10, 3)->by('lupa:' . $email),
                Limit::perHour(10)->by('lupa-ip:' . $request->ip()),
            ];
        });

        // Reset password: 10 percobaan/menit per IP (kode sendiri juga hangus setelah 5 kali salah).
        RateLimiter::for('reset-password', fn (Request $request) => Limit::perMinute(10)->by('reset:' . $request->ip()));

        // Pendaftaran: 5 akun/jam per IP.
        RateLimiter::for('daftar', fn (Request $request) => Limit::perHour(5)->by('daftar:' . $request->ip()));

        // API umum: 120 permintaan/menit per pengguna (token) atau per IP untuk tamu.
        // RateLimiter::for('api', function (Request $request) {
        //     $token = $request->bearerToken();

        //     return Limit::perMinute(120)->by($token ? 'token:' . sha1($token) : 'ip:' . $request->ip());
        // });
        RateLimiter::for('api', function (Request $request) {
            $token = $request->bearerToken();

            return Limit::perMinute(120)->by($token ? 'token:' . sha1($token) : 'ip:' . $request->ip());
        });
    }
}
