<?php

/*
|--------------------------------------------------------------------------
| Pengaturan Keamanan API (ME)
|--------------------------------------------------------------------------
| Semua opsi "mode pengembangan" di bawah selalu dimatikan paksa saat
| APP_ENV=production, apa pun nilai .env-nya.
*/

return [

    // Mode tugas UTS: menyalakan identitas statis, CRUD produk tanpa kunci admin, dan simulasi
    // pembayaran sekaligus (lihat App\Support\Keamanan). Wajib false / tidak diisi di produksi.
    'mode_uts' => (bool) env('MODE_UTS', false),

    // Mode identitas statis lama (header X-Pelanggan-Id / ?pelanggan_id=) tanpa token.
    // Siapa pun bisa menyamar sebagai pelanggan mana pun bila ini aktif.
    'izinkan_id_statis' => (bool) env('IZINKAN_ID_STATIS', false),

    // Izinkan aplikasi menandai pesanan 'dibayar' sendiri (tombol SIMULASI BAYAR).
    // Di produksi status lunas HANYA boleh datang dari callback/cek status Midtrans.
    'izinkan_simulasi_bayar' => (bool) env('IZINKAN_SIMULASI_BAYAR', false),

    // Masa berlaku token login pelanggan (hari).
    'masa_berlaku_token_hari' => (int) env('MASA_BERLAKU_TOKEN_HARI', 30),

    // Kunci untuk endpoint tulis produk (POST/PUT/DELETE /api/produk), dikirim via
    // header X-Admin-Key. Kosong = endpoint tulis produk ditolak seluruhnya.
    'kunci_api_admin' => env('KUNCI_API_ADMIN'),

    // Daftar IP load balancer/reverse proxy yang dipercaya (pisahkan koma), mis. "10.0.0.2".
    // Isi "*" hanya bila app server tidak bisa diakses langsung dari internet.
    'proxy_terpercaya' => env('TRUSTED_PROXIES'),

];
