<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PengaturanToko extends Model
{
    /** Origin bawaan bila admin belum mengatur: Gambir, Jakarta Pusat (ID destinasi RajaOngkir Komerce V1). */
    public const KOTA_ID_DEFAULT = '17601';

    public const ALAMAT_DEFAULT = 'Jl. Medan Merdeka Barat No. 1, Gambir';

    protected $table = 'pengaturan_toko';

    protected $fillable = [
        'nama_toko',
        'telepon',
        'email',
        'alamat_lengkap',
        'kota_id',
        'nama_kota',
        'nama_kecamatan',
        'provinsi_id',
        'nama_provinsi',
        'kode_pos',
        'kurir_aktif',
        'biaya_penanganan',
        'tentang_kami_md',
    ];

    protected $casts = [
        'biaya_penanganan' => 'integer',
    ];

    /** Biaya penanganan bawaan (rupiah per pesanan) bila admin belum mengaturnya. */
    public const BIAYA_PENANGANAN_DEFAULT = 5000;

    public static function biayaPenanganan(): int
    {
        return max(0, (int) (static::getPengaturan()->biaya_penanganan ?? self::BIAYA_PENANGANAN_DEFAULT));
    }

    /**
     * Dapatkan satu-satunya baris data profil & konfigurasi toko.
     * Jika belum ada di database, buat otomatis dengan konfigurasi default.
     */
    public static function getPengaturan(): self
    {
        return static::firstOrCreate(
            ['id' => 1],
            [
                'nama_toko' => 'ME Atelier',
                'telepon' => '081234567890',
                'email' => 'contact@me-atelier.com',
                'alamat_lengkap' => self::ALAMAT_DEFAULT,
                'kota_id' => self::KOTA_ID_DEFAULT,
                'nama_kota' => 'JAKARTA PUSAT',
                'nama_kecamatan' => 'GAMBIR',
                'provinsi_id' => null,
                'nama_provinsi' => 'DKI JAKARTA',
                'kode_pos' => '10110',
                'kurir_aktif' => 'jne,sicepat,jnt,pos',
                'tentang_kami_md' => self::tentangKamiDefaultMd(),
            ]
        );
    }

    public static function tentangKamiDefaultMd(): string
    {
        return <<<'MD'
# ME — Toko Online Pakaian & Aksesori

Aplikasi e-commerce fashion editorial minimalis (**Toko ME**) yang menghadirkan koleksi pakaian & aksesori kurasi studio dengan pengalaman belanja cepat, aman, dan transparan.

---

## Tim Developer

- **Melany Kresna P** — *Project Manager*: Mengoordinasikan perencanaan sprint, pembagian tugas tim, pemantauan progres pengerjaan, sinkronisasi lintas divisi, serta memastikan seluruh target fitur dan rilis tercapai tepat waktu.
- **M Auril Aditya N** — *Mobile + Backend Developer*: Merancang dan mengimplementasikan arsitektur Clean Architecture pada aplikasi Flutter, membangun layanan REST API & logika bisnis inti di Laravel (checkout, ME Pay, chat, FCM, R2), serta mengintegrasikan sistem end-to-end.
- **Syani Carissa** — *QA (Quality Assurance)*: Menyusun skenario pengujian fungsional & regresi, melakukan verifikasi alur pengguna pada aplikasi mobile dan panel admin, serta mengawal stabilitas test suite otomatis.
- **Nada Hanunisa** — *API Developer*: Merancang, mendokumentasikan, dan memelihara kontrak endpoint REST API agar respons konsisten, aman, dan sesuai standar integrasi klien.
- **Fichri Aditya N** — *Database + Bug Hunter*: Mengelola perancangan skema basis data relasional, migrasi, indeks, dan integritas transaksi, sekaligus menelusuri dan menuntaskan bug lintas sistem.
- **Audina Ike Wati** — *Mobile Front End Developer*: Mengimplementasikan antarmuka pengguna Flutter bergaya editorial minimalis yang responsif dan konsisten, serta memastikan pengalaman pengguna berjalan mulus.
- **Devia Amanda** — *System Analis*: Menganalisis kebutuhan bisnis dan persyaratan sistem, memetakan alur proses bisnis (stok per varian, pembayaran, pengiriman, retur), serta menyusun spesifikasi teknis.

---

## Fitur Utama Sistem

- **Katalog, Lookbook & Favorit:** Hero banner dinamis, produk baru tiba, kurasi lookbook, filter kategori Wanita/Pria, pencarian, dan wishlist tersinkron.
- **Stok Per Varian (Ukuran × Warna):** Validasi stok atomik di server saat checkout agar stok selalu akurat.
- **Keranjang & Mode Offline-First:** Cache SQLite lokal, antrean aksi offline, serta cache foto untuk pengalaman tetap responsif.
- **Checkout, Midtrans, COD & ME Pay:** Pembayaran via Midtrans (QRIS/VA/Snap), COD, atau dompet saldo internal **ME Pay** dengan jaminan transaksi atomik.
- **Lacak Pengiriman, Retur & Chat:** Pemantauan status pesanan dan rute kurir, pengajuan retur, notifikasi push FCM, serta fitur chat pribadi dan grup.
MD;
    }

    /**
     * Ambil ID kota asal pengiriman default untuk RajaOngkir.
     */
    public static function getOriginKotaId(): string
    {
        return (string) (static::getPengaturan()->kota_id ?: self::KOTA_ID_DEFAULT);
    }
}

