<?php

use App\Http\Controllers\Web\PortalKurirController;
use App\Http\Controllers\Web\PortalTokoController;
use App\Models\Pesanan;
use App\Support\StatusPesanan;
use Illuminate\Support\Facades\Route;

Route::get('/login', fn () => redirect('/admin/login'))->name('login');

Route::middleware('auth')->group(function () {
    Route::get('/', fn () => redirect()->route('portal.index'));

    Route::get('/portal', function () {
        $perluAksi = Pesanan::whereIn('status', StatusPesanan::PERLU_TINDAKAN)->count();
        $sedangDikirim = Pesanan::where('status', 'dikirim')->count();

        return view('portal.index', compact('perluAksi', 'sedangDikirim'));
    })->name('portal.index');

    Route::get('/toko', [PortalTokoController::class, 'index'])->name('portal.toko');
    Route::post('/toko/pesanan/{pesanan}/status', [PortalTokoController::class, 'updateStatus'])
        ->name('portal.toko.status');

    Route::get('/kurir', [PortalKurirController::class, 'index'])->name('portal.kurir');
    Route::post('/kurir/pesanan/{pesanan}/selesai', [PortalKurirController::class, 'tandaiSelesai'])
        ->name('portal.kurir.selesai');
});
