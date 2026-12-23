# ME — Toko Online Pakaian & Aksesori

Aplikasi e-commerce fashion editorial minimalis (**Toko ME**) berbasis monorepo yang mencakup **aplikasi mobile Flutter**, **backend REST API & panel admin Laravel 12 + Filament 5**, serta **arsitektur deployment multi-node 4 VPS**.

---

## 1. Tim Developer

| Nama | Role & Tanggung Jawab |
|---|---|
| **Melany Kresna P** | **Project Manager** — Mengoordinasikan perencanaan sprint, pembagian tugas tim, pemantauan progres pengerjaan, sinkronisasi lintas divisi (mobile, backend, QA, infrastruktur), serta memastikan seluruh target fitur dan rilis tercapai tepat waktu. |
| **M Auril Aditya N** | **Server** — Membangun dan memelihara layanan server serta logika bisnis inti di Laravel (autentikasi, checkout, ME Pay, chat, FCM, R2), mengelola panel admin Filament, serta mengintegrasikan infrastruktur server hingga siap deploy. |
| **Syani Carissa** | **QA (Quality Assurance)** — Menyusun skenario pengujian fungsional & regresi, melakukan verifikasi alur pengguna pada aplikasi mobile dan panel admin, memastikan bebas bug sebelum rilis, serta mengawal stabilitas test suite otomatis. |
| **Nada Hanunisa** | **API Developer** — Merancang, mendokumentasikan, dan memelihara kontrak endpoint REST API (autentikasi, katalog, keranjang, ongkir, checkout, pembayaran, retur, dan chat) agar respons konsisten, aman, dan sesuai standar integrasi klien. |
| **Fichri Aditya N** | **Database** — Mengelola perancangan skema basis data relasional, migrasi, indeks, seeder, serta menjaga integritas dan konsistensi data transaksi (stok varian & dompet saldo). |
| **Audina Ike Wati** | **Mobile Front End Developer** — Mengimplementasikan antarmuka pengguna Flutter bergaya editorial minimalis yang responsif dan konsisten, membangun komponen UI bersama, serta memastikan pengalaman pengguna (loading, animasi, state layar) berjalan mulus. |
| **Devia Amanda** | **System Analis** — Menganalisis kebutuhan bisnis dan persyaratan sistem (*functional & non-functional requirements*), memetakan alur proses bisnis (stok per varian, pembayaran, pengiriman, retur), serta menyusun spesifikasi teknis bagi tim pengembang. |

---

## 2. Analisis Kebutuhan Sistem (System Requirements)

### A. Kebutuhan Fungsional
1. **Autentikasi & Manajemen Akun:**
   - Registrasi email, login email/password, login Google OAuth (`id_token`), lupa/reset password via OTP, edit profil, unggah foto profil, dan hapus akun (*soft delete*).
2. **Katalog, Beranda & Lookbook:**
   - Hero banner dinamis, produk baru tiba, kurasi **Lookbook**, kategori fungsional (Beranda & Jelajah), filter sub-kategori Wanita/Pria, pengurutan harga/popularitas, pencarian, dan **Wishlist / Favorit** tersinkron.
3. **Varian Produk & Konsistensi Stok:**
   - Stok disimpan per kombinasi **ukuran × warna** pada tabel `varian_produk`.
   - Keranjang tidak mengunci stok; stok divalidasi dan dikurangi secara atomik di server saat checkout (menolak dengan `409 Conflict` bila varian terpilih habis).
4. **Keranjang Belanja & Mode Offline-First:**
   - Cache SQLite lokal (`BasisDataLokal`), antrean aksi offline (`KeranjangOffline`), serta cache gambar (`CacheFoto` / `flutter_cache_manager`) untuk banner, lookbook, produk, dan avatar.
5. **Alamat & Perhitungan Ongkir:**
   - Buku alamat multi-alamat, penentuan alamat utama, pemilihan destinasi (provinsi/kota/kecamatan), integrasi koordinat GPS/peta Leaflet, dan estimasi tarif kurir dari server.
6. **Checkout, Pembayaran & ME Pay:**
   - Checkout multi-langkah dengan kunci idempoten agar transaksi ganda dicegah.
   - Metode pembayaran: **Midtrans** (Snap / QRIS / Virtual Account), **COD** (dengan batas nilai & fallback dari pembayaran online gagal ke COD), serta **ME Pay** (dompet saldo internal).
   - **ME Pay:** top up saldo via QRIS / VA Midtrans, pembayaran checkout instan, refund otomatis saat pembatalan pesanan, mutasi riwayat, dan penyesuaian saldo admin dengan jejak audit.
7. **Pesanan, Pelacakan, Retur & Notifikasi:**
   - Riwayat pesanan, rincian pesanan, unggah bukti transaksi, lacak pengiriman & rute kurir, pengajuan retur barang, serta push notification seketika via **Firebase Cloud Messaging (FCM)** dan email transaksi.
8. **Chat Sosial & Dukungan:**
   - Pertemanan (cari kode/profil, kirim/terima/tolak permintaan), obrolan pribadi & grup, kirim teks/foto/dokumen/tautan produk, balas pesan (*reply*), hapus pesan, salin pesan, indikator mengetik & status baca, serta `@tag` anggota grup.
9. **Panel Admin & Portal Operasional:**
   - Panel admin **Filament 5** untuk pengelolaan produk, varian, hero banner, lookbook, pesanan, retur, kurir, aset tampilan, dan saldo ME Pay.
   - Portal web operasional kurir & toko untuk pembaruan status pengiriman.

### B. Kebutuhan Non-Fungsional
- **Keamanan & Integritas Data:** *Server-side truth* untuk harga, subtotal, ongkir, dan saldo; update saldo atomik (`increment`/`decrement` bersyarat + `lockForUpdate`); validasi *signature* webhook Midtrans; *rate limiting* endpoint autentikasi dan API.
- **Arsitektur & Keterpeliharaan:** Clean Architecture per fitur (`domain` / `data` / `presentation`) di Flutter tanpa `setState` pada layar fitur, dan repositori kontrak agar dapat diuji dengan unit/widget test tanpa jaringan.
- **Ketersediaan & Skalabilitas:** Penyimpanan media di **Cloudflare R2** (fallback disk `public`), sinkronisasi sesi & cache lintas node melalui **Redis**, serta *load balancing* Nginx *round-robin* dengan *failover*.
- **Kompatibilitas Mobile:** Mendukung perangkat Android hingga **Android 13+** (`POST_NOTIFICATIONS`, `READ_MEDIA_IMAGES`, *predictive back*), optimasi ukuran build (`--split-per-abi` / `--target-platform android-arm64`, `--obfuscate`, tree-shaking ikon).

---

## 3. Arsitektur & Teknologi

| Komponen | Teknologi Utama |
|---|---|
| **Mobile App** | Flutter (Dart `^3.11.5`), Dio, Provider, `ChangeNotifier` / `ValueNotifier`, SQLite (`sqflite`), `flutter_cache_manager`, Firebase Messaging, Google Sign-In |
| **Backend & Admin** | Laravel 12 (PHP `^8.2`), Filament 5, Laravel Reverb, Midtrans PHP SDK, Flysystem S3 (Cloudflare R2) |
| **Database & Cache** | MySQL 8.0 / SQLite (dev & test), Redis 7 (session & cache store multi-node) |
| **Infrastruktur VPS** | 4 VPS Ubuntu 24.04 LTS: 1 Nginx Load Balancer + 2 Docker App Server (PHP-FPM 8.3 + Nginx) + 1 Database/Redis Server |

### Struktur Repositori
```text
me-app/
├── backend/                    # Laravel 12 REST API + Filament 5 Admin + Portal Web
│   ├── app/
│   │   ├── Console/Commands/   # Command migrasi media ke R2 (media:pindah-ke-r2)
│   │   ├── Filament/           # Resource admin Filament 5
│   │   ├── Http/Controllers/   # API & Web Portal controllers
│   │   ├── Models/             # Model domain (Produk, Varian, Pesanan, DompetMePay, dll.)
│   │   ├── Services/           # MePayService, MidtransService, PenghitungOngkir, dll.
│   │   └── Support/            # Helper Media R2 & StatusPesanan
│   ├── config/                 # Konfigurasi filesystems (disk r2), services, dll.
│   ├── database/               # Migrasi, seeder, dan data katalog awal
│   ├── routes/                 # api.php & web.php
│   └── tests/Feature/          # Tes fitur PHPUnit
├── mobile/                     # Aplikasi Flutter (paket fashion_store)
│   ├── lib/
│   │   ├── core/               # Tipe lintas fitur (Hasil<T>)
│   │   ├── fitur/              # Modul Clean Architecture (domain / data / presentation)
│   │   │   ├── akun, alamat, auth, beranda, bukti_transaksi, chat,
│   │   │   ├── checkout, katalog, keranjang, lacak_pengiriman, lookbook,
│   │   │   ├── me_pay, metode_pembayaran, notifikasi, pembayaran,
│   │   │   └── produk_admin, retur, rincian_pesanan, rincian_produk, riwayat_pesanan
│   │   ├── models/             # Model JSON Dart
│   │   ├── services/           # LayananApi (Dio), BasisDataLokal, CacheFoto, State*
│   │   └── widgets/            # Komponen UI bersama
│   ├── test/                   # Unit & widget tests Flutter
│   ├── ARSITEKTUR.md           # Panduan konvensi arsitektur mobile
│   └── RINGKASAN_PENGERJAAN.md # Catatan teknis & serah-terima pengembangan
├── deploy/                     # Konfigurasi Docker Compose, Nginx LB, & panduan 4 VPS
├── docs/                       # Dokumentasi API & ERD
└── README.md
```

---

## 4. Ringkasan Endpoint API Utama (`backend/routes/api.php`)

- **Autentikasi & Profil:** `/api/auth/register`, `/api/auth/login`, `/api/auth/google`, `/api/auth/lupa-password`, `/api/auth/reset-password`, `/api/auth/me`, `/api/auth/profil`, `/api/auth/foto`, `/api/auth/akun`
- **Katalog & Konten:** `/api/hero-banners`, `/api/lookbook`, `/api/produk`, `/api/produk/{id}`, `/api/favorit/*`
- **Keranjang & Alamat:** `/api/keranjang/*`, `/api/alamat/*`, `/api/kurir`, `/api/ongkir`, `/api/provinsi`, `/api/kota`, `/api/kecamatan`
- **Checkout & Pembayaran:** `/api/checkout/estimasi`, `/api/checkout/promo`, `/api/checkout`, `/api/checkout/cod`, `/api/pesanan/{id}/fallback-cod`, `/api/payment/status/{orderId}`, `/api/payment/callback`
- **ME Pay:** `/api/me-pay`, `/api/me-pay/riwayat`, `/api/me-pay/topup`, `/api/me-pay/topup/{referensi}`
- **Pesanan & Retur:** `/api/pesanan`, `/api/pesanan/{id}`, `/api/pesanan/{id}/status`, `/api/pesanan/{id}/retur`
- **Chat & Perangkat:** `/api/chat/profil`, `/api/chat/cari`, `/api/chat/teman/*`, `/api/chat/percakapan/*`, `/api/chat/perangkat`

---

## 5. Panduan Menjalankan Proyek

### Setup Cepat Setelah `git clone` (Sekali Jalan)
- **Windows:** klik dua kali atau jalankan `setup_proyek.bat`, lalu jalankan server dengan `jalankan_server.bat` dan aplikasi dengan `jalankan_aplikasi.bat`.
- **macOS / Linux:** jalankan `chmod +x setup_proyek.sh && ./setup_proyek.sh`.

Skrip setup otomatis menyiapkan `.env`, `APP_KEY`, dependensi Composer & Flutter, symlink storage, serta database (memakai MySQL jika aktif, atau otomatis beralih ke SQLite lokal bila MySQL tidak aktif) beserta seeder awal.

### A. Backend (Laravel) — Manual
```bash
cd backend
composer run setup
php artisan serve --host=0.0.0.0 --port=8000
```
Jalankan tes backend:
```bash
cd backend
php artisan test
```

### B. Mobile (Flutter)
```bash
cd mobile
flutter pub get
flutter run
```
Build APK rilis ukuran ringkas (`arm64-v8a`):
```bash
cd mobile
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/app/outputs/symbols
```
Jalankan analisis & tes mobile:
```bash
cd mobile
flutter analyze
flutter test -j 1
```

### C. Deployment Produksi (VPS)
Panduan lengkap arsitektur 4 VPS tersedia di [deploy/PANDUAN_DEPLOY_4_VPS.md](deploy/PANDUAN_DEPLOY_4_VPS.md) dan [deploy/RINGKASAN_VPS.md](deploy/RINGKASAN_VPS.md). Untuk pembaruan di node app (`server2` & `server3`):
```bash
cd /opt/me-app
git pull origin fitur/siap-clone-dan-peta
docker compose -f deploy/docker-compose.app.yml up -d --build
```
