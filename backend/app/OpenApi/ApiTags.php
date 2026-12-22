<?php

namespace App\OpenApi;

use OpenApi\Attributes as OA;

/**
 * Deklarasi tag Swagger secara eksplisit agar urutan grup di dokumentasi
 * mengikuti alur utama toko dulu, baru fitur tambahan di bawahnya.
 * Tag yang dipakai operation tapi tidak dideklarasikan di sini tetap
 * otomatis ditambahkan di akhir oleh AugmentTags.
 */
#[OA\Tag(name: 'Alamat', description: 'Buku alamat pelanggan untuk checkout')]
#[OA\Tag(name: 'Auth', description: 'Registrasi, login (email/password & Google), profil, dan sesi')]
#[OA\Tag(name: 'Checkout', description: 'Estimasi, validasi promo, pembuatan pesanan & fallback COD')]
#[OA\Tag(name: 'Katalog', description: 'Produk, varian, gambar, hero banner, dan lookbook')]
#[OA\Tag(name: 'Keranjang', description: 'Keranjang belanja per item varian')]
#[OA\Tag(name: 'Referensi & Ongkir', description: 'Kurir, metode pembayaran, pengaturan toko, dan cek ongkir RajaOngkir')]
#[OA\Tag(name: 'Pembayaran', description: 'Callback & status pembayaran Midtrans')]
#[OA\Tag(name: 'Pesanan', description: 'Riwayat dan rincian pesanan, ubah status, retur')]
#[OA\Tag(name: 'Retur', description: 'Pengajuan retur & refund pesanan')]
#[OA\Tag(name: 'Favorit', description: 'Favorit/wishlist produk per akun')]
#[OA\Tag(name: 'Chat & Pertemanan', description: 'Pertemanan via kode profil, obrolan pribadi & grup')]
#[OA\Tag(name: 'ME Pay', description: 'Dompet saldo: top up QRIS/VA dan pembayaran checkout')]
class ApiTags
{
}
