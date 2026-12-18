<?php

use App\Http\Controllers\Api\AlamatController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ChatController;
use App\Http\Controllers\Api\TemanController;
use App\Http\Controllers\Api\CheckoutController;
use App\Http\Controllers\Api\HeroBannerController;
use App\Http\Controllers\Api\LookbookController;
use App\Http\Controllers\Api\FavoritController;
use App\Http\Controllers\Api\KeranjangController;
use App\Http\Controllers\Api\KurirController;
use App\Http\Controllers\Api\LupaPasswordController;
use App\Http\Controllers\Api\MePayController;
use App\Http\Controllers\Api\MetodePembayaranController;
use App\Http\Controllers\Api\OngkirController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PesananController;
use App\Http\Controllers\Api\ProdukController;
use App\Http\Controllers\Api\ReturController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes - Toko Online Pakaian & Aksesori (ME)
|--------------------------------------------------------------------------
| Semua 14 endpoint wajib sesuai Bagian 5 PRD
| Semua respon dibungkus dalam format standar (status, code, message, data, errors)
*/

// === AUTH (Publik) — dibatasi ketat untuk mencegah brute force & spam akun ===
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:daftar');
Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:masuk');
Route::post('/auth/google', [AuthController::class, 'loginGoogle'])->middleware('throttle:masuk');
Route::post('/auth/lupa-password', [LupaPasswordController::class, 'kirimKode'])->middleware('throttle:lupa-password');
Route::post('/auth/reset-password', [LupaPasswordController::class, 'reset'])->middleware('throttle:reset-password');

// Semua endpoint di bawah ini (kecuali callback Midtrans & gambar) dibatasi limiter 'api'.
Route::middleware('throttle:api')->group(function () {

// === AUTH (Butuh Login) ===
Route::middleware('auth.pelanggan')->group(function () {
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::put('/auth/profil', [AuthController::class, 'updateProfil']);
    Route::post('/auth/foto', [AuthController::class, 'updateFoto']);
    Route::delete('/auth/akun', [AuthController::class, 'hapusAkun'])->middleware('throttle:masuk');
});

// 1. Endpoint Produk — baca dapat diakses guest, tulis khusus admin (X-Admin-Key)
Route::get('/hero-banners', [HeroBannerController::class, 'index']);
Route::get('/banners', [HeroBannerController::class, 'index']);
Route::get('/lookbook', [LookbookController::class, 'index']);
Route::get('/lookbooks', [LookbookController::class, 'index']);
Route::get('/produk', [ProdukController::class, 'index']);
Route::get('/produk/{id}', [ProdukController::class, 'show']);
Route::middleware('auth.admin')->group(function () {
    Route::post('/produk', [ProdukController::class, 'store']);
    Route::put('/produk/{id}', [ProdukController::class, 'update']);
    Route::delete('/produk/{id}', [ProdukController::class, 'destroy']);
});

// 2. Endpoint Keranjang (Item per varian, subtotal server) — butuh login
Route::middleware('auth.pelanggan')->group(function () {
    Route::get('/keranjang', [KeranjangController::class, 'index']);
    Route::post('/keranjang', [KeranjangController::class, 'store']);
    Route::put('/keranjang/{id}', [KeranjangController::class, 'update']);
    Route::delete('/keranjang/{id}', [KeranjangController::class, 'destroy']);
});

// 2.5 Buku Alamat pelanggan (dipakai halaman Akun & Checkout) — butuh login
Route::middleware('auth.pelanggan')->group(function () {
    Route::get('/alamat', [AlamatController::class, 'index']);
    Route::post('/alamat', [AlamatController::class, 'store']);
    Route::put('/alamat/{id}', [AlamatController::class, 'update']);
    Route::patch('/alamat/{id}/utama', [AlamatController::class, 'jadikanUtama']);
    Route::delete('/alamat/{id}', [AlamatController::class, 'destroy']);
});

// 2.6 Chat: pertemanan via ID profil, obrolan pribadi & grup — butuh login
Route::middleware('auth.pelanggan')->prefix('chat')->group(function () {
    Route::get('/profil', [TemanController::class, 'profilSaya']);
    Route::get('/cari', [TemanController::class, 'cari']);
    Route::get('/teman', [TemanController::class, 'daftarTeman']);
    Route::post('/teman', [TemanController::class, 'kirimPermintaan'])->middleware('throttle:30,1');
    Route::get('/teman/permintaan', [TemanController::class, 'daftarPermintaan']);
    Route::post('/teman/permintaan/{id}/terima', [TemanController::class, 'terima']);
    Route::post('/teman/permintaan/{id}/tolak', [TemanController::class, 'tolak']);
    Route::delete('/teman/permintaan/{id}', [TemanController::class, 'batal']);
    Route::delete('/teman/{pelangganId}', [TemanController::class, 'hapus']);

    Route::post('/perangkat', [ChatController::class, 'daftarPerangkat']);
    Route::delete('/perangkat', [ChatController::class, 'hapusPerangkat']);

    Route::get('/ringkasan', [ChatController::class, 'ringkasan']);
    Route::get('/percakapan', [ChatController::class, 'daftar']);
    Route::post('/percakapan/pribadi', [ChatController::class, 'bukaPribadi']);
    Route::post('/percakapan/grup', [ChatController::class, 'buatGrup']);
    Route::get('/percakapan/{id}', [ChatController::class, 'detail']);
    Route::get('/percakapan/{id}/pesan', [ChatController::class, 'pesan']);
    Route::post('/percakapan/{id}/pesan', [ChatController::class, 'kirim']);
    Route::post('/percakapan/{id}/anggota', [ChatController::class, 'tambahAnggota']);
    Route::post('/percakapan/{id}/keluar', [ChatController::class, 'keluar']);
    Route::get('/percakapan/{id}/status', [ChatController::class, 'status']);
    Route::post('/percakapan/{id}/mengetik', [ChatController::class, 'mengetik']);
    Route::delete('/percakapan/{id}/pesan/{pesanId}', [ChatController::class, 'hapusPesan']);
    Route::post('/percakapan/{id}/admin', [ChatController::class, 'jadikanAdmin']);
    Route::post('/percakapan/{id}/profil', [ChatController::class, 'ubahProfilGrup']);
});

// 3. Endpoint Kurir & Metode Pembayaran — dapat diakses guest
Route::get('/kurir', [KurirController::class, 'index']);
Route::get('/metode-pembayaran', [MetodePembayaranController::class, 'index']);

// 3.5 Endpoint Ongkir Real-time (RajaOngkir) & Profil Toko — dapat diakses guest
Route::get('/pengaturan-toko', [OngkirController::class, 'getPengaturanToko']);
Route::post('/ongkir', [OngkirController::class, 'cekOngkir']);
Route::get('/kota', [OngkirController::class, 'getKota']);
Route::get('/provinsi', [OngkirController::class, 'getProvinsi']);
Route::get('/kecamatan', [OngkirController::class, 'getKecamatan']);

// 3.9 Favorit per akun — butuh login
Route::middleware('auth.pelanggan')->prefix('favorit')->group(function () {
    Route::get('/', [FavoritController::class, 'index']);
    Route::post('/sinkron', [FavoritController::class, 'sinkron']);
    Route::post('/{produkId}', [FavoritController::class, 'store'])->whereNumber('produkId');
    Route::delete('/{produkId}', [FavoritController::class, 'destroy'])->whereNumber('produkId');
});

// 3.95 ME Pay (dompet saldo): top up via Midtrans QRIS / VA, dipakai di checkout — butuh login
Route::middleware('auth.pelanggan')->prefix('me-pay')->group(function () {
    Route::get('/', [MePayController::class, 'index']);
    Route::get('/riwayat', [MePayController::class, 'riwayat']);
    Route::post('/topup', [MePayController::class, 'topup']);
    Route::get('/topup/{referensi}', [MePayController::class, 'statusTopup']);
});

// 4. Endpoint Checkout (Transaksi atomik, lockForUpdate, idempotensi) — butuh login
Route::middleware('auth.pelanggan')->group(function () {
    Route::post('/checkout/estimasi', [CheckoutController::class, 'estimate']);
    Route::post('/checkout/promo', [CheckoutController::class, 'cekPromo']);
    Route::post('/checkout', [CheckoutController::class, 'store']);
    Route::post('/checkout/cod', [CheckoutController::class, 'storeCod']);
    Route::post('/pesanan/{id}/fallback-cod', [CheckoutController::class, 'fallbackCod']);
});

// 4.5 Endpoint status pembayaran — publik
Route::get('/payment/status/{orderId}', [PaymentController::class, 'checkStatus']);
Route::get('/payment/status-midtrans', [PaymentController::class, 'statusMidtrans']);

// 5. Endpoint Pesanan & Ubah Status — butuh login
Route::middleware('auth.pelanggan')->group(function () {
    Route::get('/pesanan', [PesananController::class, 'index']);
    Route::get('/pesanan/{id}', [PesananController::class, 'show']);
    Route::patch('/pesanan/{id}/status', [PesananController::class, 'updateStatus']);
    Route::get('/pesanan/{id}/retur', [ReturController::class, 'show']);
    Route::post('/pesanan/{id}/retur', [ReturController::class, 'store']);
});

}); // akhir grup throttle:api

// Callback Midtrans — publik, diverifikasi lewat signature_key, tidak dibatasi limiter
// agar notifikasi pembayaran tidak pernah ditolak.
Route::post('/payment/callback', [PaymentController::class, 'callback']);

// 6. Endpoint Gambar Produk, Lampiran Chat & Banner dari Storage (CORS-enabled untuk Flutter Web & Mobile)
Route::get('/chat/lampiran/{filename}', function ($filename) {
    $cleanName = basename($filename);
    $path = storage_path('app/public/chat/' . $cleanName);
    if (!file_exists($path)) {
        // Berkas lama sudah dipindah ke R2: arahkan ke CDN.
        if (\App\Support\Media::pakaiR2()) {
            return redirect()->away(\App\Support\Media::urlCdn('chat', $cleanName), 302, ['Cache-Control' => 'public, max-age=86400']);
        }
        abort(404, 'Lampiran tidak ditemukan.');
    }
    $mime = mime_content_type($path) ?: 'application/octet-stream';
    return response()->file($path, [
        'Content-Type' => $mime,
        'Access-Control-Allow-Origin' => '*',
        'Access-Control-Allow-Methods' => 'GET, OPTIONS',
        'Cache-Control' => 'public, max-age=86400',
    ]);
});

Route::get('/gambar/{filename}', function ($filename) {
    $cleanName = basename($filename);
    $path = storage_path('app/public/produk/' . $cleanName);
    if (!file_exists($path)) {
        $path = storage_path('app/public/' . $filename);
    }
    if (!file_exists($path) && \App\Support\Media::pakaiR2() && $cleanName !== '') {
        // Berkas sudah ada di R2: arahkan ke CDN agar tidak lewat PHP.
        return redirect()->away(\App\Support\Media::urlCdn('produk', $cleanName), 302, ['Cache-Control' => 'public, max-age=86400']);
    }
    if (!file_exists($path)) {
        $fallback = storage_path('app/public/produk/1.jpg');
        if (file_exists($fallback)) {
            $path = $fallback;
        } else {
            abort(404, 'Gambar tidak ditemukan: ' . $cleanName);
        }
    }
    $mime = mime_content_type($path) ?: 'image/jpeg';
    return response()->file($path, [
        'Content-Type' => $mime,
        'Access-Control-Allow-Origin' => '*',
        'Access-Control-Allow-Methods' => 'GET, OPTIONS',
        'Cache-Control' => 'public, max-age=86400',
    ]);
})->where('filename', '.*');

