<?php

use App\Http\Controllers\Web\PortalAuthController;
use App\Http\Controllers\Web\PortalKurirController;
use App\Http\Controllers\Web\PortalProdukController;
use App\Http\Controllers\Web\PortalTokoController;
use App\Models\Pesanan;
use App\Support\StatusPesanan;
use Illuminate\Support\Facades\Route;

Route::middleware('guest')->group(function () {
    Route::get('/login', [PortalAuthController::class, 'showLogin'])->name('login');
    Route::post('/login', [PortalAuthController::class, 'login'])->name('login.post');
});

Route::middleware('auth')->group(function () {
    Route::post('/logout', [PortalAuthController::class, 'logout'])->name('portal.logout');

    Route::get('/', fn () => redirect()->route('portal.index'));

    Route::get('/portal', function () {
        $perluAksi = Pesanan::whereIn('status', StatusPesanan::PERLU_TINDAKAN)->count();
        $sedangDikirim = Pesanan::where('status', 'dikirim')->count();

        return view('portal.index', compact('perluAksi', 'sedangDikirim'));
    })->name('portal.index');

    Route::get('/toko', [PortalTokoController::class, 'index'])->name('portal.toko');
    Route::post('/toko/pesanan/{pesanan}/status', [PortalTokoController::class, 'updateStatus'])
        ->name('portal.toko.status');

    Route::get('/toko/produk', [PortalProdukController::class, 'index'])->name('portal.toko.produk');
    Route::post('/toko/produk', [PortalProdukController::class, 'store'])->name('portal.toko.produk.store');
    Route::post('/toko/produk/{produk}/toggle', [PortalProdukController::class, 'toggleTersedia'])
        ->name('portal.toko.produk.toggle');
    Route::post('/toko/varian/{varian}/stok', [PortalProdukController::class, 'updateStokVarian'])
        ->name('portal.toko.varian.stok');

    Route::get('/kurir', [PortalKurirController::class, 'index'])->name('portal.kurir');
    Route::post('/kurir/pesanan/{pesanan}/lanjutkan', [PortalKurirController::class, 'lanjutkanPerjalanan'])
        ->name('portal.kurir.lanjutkan');
    Route::post('/kurir/pesanan/{pesanan}/selesai', [PortalKurirController::class, 'tandaiSelesai'])
        ->name('portal.kurir.selesai');
});
