# Ringkasan Pengerjaan — Toko ME (serah-terima)

Dokumen ini merangkum pekerjaan satu sesi panjang agar bisa dilanjutkan oleh AI/engineer lain.
Tanggal sesi: Desember 2026. Bahasa kerja dengan pemilik proyek: **Bahasa Indonesia**.

## 1. Proyek

- Monorepo `me-app/`:
  - `mobile/` — Flutter (paket `fashion_store`, UI memakai `package:material_ui/material_ui.dart`).
  - `backend/` — Laravel 12 + Filament 5 (admin).
  - `deploy/` — panduan deploy 4 VPS + konfigurasi nginx load balancer.
- Branch aktif: `fitur/siap-clone-dan-peta`. Branch utama: `main`.
- HTTP hanya lewat **Dio** (`lib/services/layanan_api.dart`), tanpa GetX. State: `ChangeNotifier`, `ValueNotifier` statis (`StatePengguna`, `StateAlamat`, `StateKatalog`), Provider.
- Offline-first: cache SQLite (`BasisDataLokal`), antrean offline, `CacheFoto` (flutter_cache_manager).

## 2. Aturan dari pemilik proyek (tetap berlaku)

- Balas dalam Bahasa Indonesia.
- **Jangan commit/push** kecuali diminta. Pesan commit harus diakhiri `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.
- Jangan membaca/menampilkan/mengirim isi `.env` dan `password.txt`. Jangan meminta Secret Access Key R2; nilai `.env` diisi pemilik sendiri. Jangan commit file itu.
- Instruksi `CLAUDE.md` untuk memasang `laravel/boost` sengaja dilewati (pemilik sudah diberi tahu).
- Data pribadi pemilik (email, nama) tidak boleh dikirim ke layanan luar.

## 3. Yang dikerjakan di sesi ini

1. **UI konsisten:** tombol header dan lencana notifikasi seragam (`LencanaHeader`, `TombolIkonHeader`, `AppSize.headerIkon = 22`); sudut objek login/daftar melengkung (`TemaFormulirMelengkung`, radius 16).
2. **Chat:** fitur salin pesan.
3. **Cloudflare R2** sebagai penyimpanan media (backend): disk `r2` di `config/filesystems.php`, helper `App\Support\Media` (fallback ke disk `public` bila konfigurasi R2 tidak lengkap), perintah `php artisan media:pindah-ke-r2` (131 berkas sudah dimigrasi), redirect CDN di `routes/api.php`, tes `MediaR2Test`. Domain CDN: `cdn.seller-me-commerce.web.id`.
4. **Offline-first** untuk gambar banner/lookbook/avatar: `CacheFoto.unduhDariJson(...)` dipanggil setelah respons sukses di `LayananApi.ambilHeroBanner/ambilLookbook`.
5. **Penghapusan `setState`** dari seluruh `lib/screens`; pengganti: controller `ChangeNotifier` + `ListenableBuilder`.
6. **Migrasi Clean Architecture per fitur** (lihat §4–§5).

## 4. Arsitektur target (baca `mobile/ARSITEKTUR.md`)

```
lib/fitur/<fitur>/
  domain/        kontrak repositori (abstract), use case (1 kelas/berkas di usecases/), aturan murni tanpa Flutter
  data/          *RepositoryImpl membungkus LayananApi / plugin — satu-satunya yang menyentuh API/plugin
  presentation/  controller (ChangeNotifier, guard _dibuang, dispose) + halaman (hanya UI)
```

Konvensi:
- Hasil operasi: `Hasil<T>` di `lib/core/hasil.dart` → `Sukses(data, {tertunda})` / `Gagal(pesan, {kode, errors})`.
- Halaman menerima `repositori` (dan dependensi plugin) lewat konstruktor dengan nilai bawaan implementasi nyata, agar tes memakai fake.
- Domain tidak mengimpor `services/`, `LayananApi`, atau plugin.
- Tidak ada `setState` / `StatefulBuilder`. `PengendaliTampilan` (`services/pengendali_tampilan.dart`) adalah kelas lama; masih dipakai di `main.dart` dan beberapa widget bersama (`widgets/kartu_produk.dart`, `modal_pilih_varian.dart`, `pemilih_varian.dart`, `peta_leaflet_widget.dart`, `peta_rute_pengiriman_widget.dart`) — belum dimigrasikan.
- Contoh acuan terbaik: `fitur/alamat/`, `fitur/rincian_pesanan/`, `fitur/checkout/`, `fitur/auth/`.

## 5. Status migrasi per fitur

### Diselesaikan dan diverifikasi langsung (analyze bersih + tes lolos)
| Fitur | Berkas tes |
|---|---|
| `bukti_transaksi` | `test/halaman_bukti_transaksi_test.dart` |
| `keranjang` | `test/keranjang_controller_test.dart` |
| `checkout` (langkah 1–3) | `test/checkout_test.dart` |
| `riwayat_pesanan` | `test/riwayat_pesanan_test.dart` |
| `rincian_pesanan` | `test/rincian_pesanan_test.dart` |
| `auth` (masuk, daftar, lupa password, lengkapi profil Google) | `test/auth_test.dart` |
| `alamat` (buku alamat, form alamat, pemilih destinasi) | `test/alamat_test.dart` |
| `retur` | `test/retur_fitur_test.dart` |
| `metode_pembayaran` | `test/metode_pembayaran_test.dart` |

### Dikerjakan subagen paralel — LAPORAN AGEN, BELUM DIVERIFIKASI ULANG
Selesai menurut laporan agen (analyze/tes mereka sendiri lolos):
- `produk_admin` (kelola produk + form produk) — `test/produk_admin_test.dart`. Catatan: tidak ada berkas lain yang mengimpor halaman ini; periksa apakah memang tidak terpasang ke menu mana pun.
- `beranda` dan `lookbook` — `test/beranda_test.dart`, `test/lookbook_test.dart`.

**Dihentikan di tengah jalan (hasil belum ditinjau):** `chat` (chat, ruang chat, pilih teman, tambah teman, info grup), `katalog` + `rincian_produk`, `pembayaran` (Midtrans/QRIS/berhasil/konfirmasi COD + `midtrans_web_helper*`), `akun` + `notifikasi` + `lacak_pengiriman`. Berkas hasilnya sudah ada di `lib/fitur/<fitur>/` dan `lib/screens/` hanya menyisakan `halaman_splash_animasi.dart` serta berkas sementara (lihat §7). Pada pengecekan terakhir `flutter analyze` hanya menampilkan 2 info (import tidak perlu di `test/chat_test.dart`), tetapi **suite tes penuh belum dijalankan setelah agen-agen itu berhenti**, dan tes untuk `katalog` serta `rincian_produk` tampaknya belum ditulis (`test/katalog_test.dart` / `test/rincian_produk_test.dart` tidak ada).

Perlakukan fitur-fitur itu sebagai "kode ada, kebenaran belum terbukti". Terutama `pembayaran` (alur uang): bandingkan dengan perilaku lama sebelum dipercaya.

## 6. Perubahan perilaku yang diketahui (semua kecil)

- Riwayat pesanan: animasi "tarik untuk segarkan" kini menunggu pengecekan status bayar (Midtrans) selesai.
- Riwayat & rincian pesanan: pemuatan otomatis di `build` (yang bisa berulang saat galat) dihapus; pemuatan lewat `mulai()` + listener login.
- Login/daftar Google: pesan "token Google tidak tersedia" disamakan (versi panjang); respons server berformat tak terduga menjadi `Gagal('Respons server tidak dikenali.')` alih-alih melempar pengecualian.
- Daftar dengan email tetap **tidak** menyinkronkan tas (login menyinkronkan). Dipertahankan; kemungkinan kelalaian lama. Mengubahnya cukup `sinkronTas: true` di `AuthController.daftar`.
- Metode pembayaran: indeks terpilih di-clamp bila daftar dimuat ulang lebih pendek (sebelumnya bisa error).
- Checkout: dua cabang kode yang terbukti tak terjangkau di `_bayarSekarang` lama (Midtrans khusus QR dan pengecekan `isCod` kedua) dihapus.

## 7. Pekerjaan tersisa / hal yang harus dicek

1. Jalankan `flutter analyze` dan `flutter test` penuh (pakai `timeout 115` atau per berkas; suite penuh ±30–50 dtk). Target: hanya **6 tes lama** yang gagal (lihat §8).
2. Tinjau dan lengkapi fitur yang dihentikan (§5). Tulis tes untuk `katalog` dan `rincian_produk`.
3. **Hapus berkas sementara** dari agen pembayaran setelah COD diverifikasi: `lib/screens/bayar_tmp_cod_old.dart` dan `test/bayar_tmp_old_test.dart` (salinan halaman COD lama untuk pembanding).
4. Perbarui bagian "Status migrasi" di `ARSITEKTUR.md`: baru mencatat sampai `metode_pembayaran`; belum memuat `beranda`, `lookbook`, `produk_admin`, `chat`, `katalog`, `rincian_produk`, `pembayaran`, `akun`, `notifikasi`, `lacak_pengiriman`.
5. Belum ada pengujian di perangkat/emulator sama sekali: login (email & Google), tas → checkout → bayar (Midtrans sandbox & COD), riwayat/rincian/lacak, alamat + GPS/peta, chat, mode offline.
6. Sisa `PengendaliTampilan` di `main.dart` dan widget bersama (§4) bila ingin benar-benar bersih.
7. Git: commit lokal `7d33523` memuat `.env`, sehingga `git push` akan terblokir (pemilik belum memilih solusi). Semua pekerjaan setelah `6aaef87` belflutter build apk --releaseum di-commit.
8. Deploy R2 di server produksi belum dilakukan: `composer install`, isi `.env`, `php artisan config:clear`, jalankan `media:pindah-ke-r2`. Opsi `--ubah-db` untuk `pelanggan.foto` belum dijalankan.
9. DNS: record A `@` untuk `seller-me-commerce.web.id` harus diarahkan ke 203.194.114.29 dan HTTPS (certbot) disiapkan — tugas pemilik. Opsional: ganti base URL API aplikasi ke domain.

## 8. Tes

- 6 tes lama sudah gagal sebelum migrasi (mencari teks huruf kapital yang tak cocok dengan UI sekarang, mis. "BUKU ALAMAT", "BERANDA"): `halaman_buku_alamat_test`, `halaman_riwayat_pesanan_login_guard_test`, `halaman_konfirmasi_cod_test`, dan 3 di `widget_test.dart`. Belum pernah dibandingkan persis dengan kondisi sebelum perubahan.
- Hitungan terakhir yang terverifikasi sebelum agen paralel: 160 lolos / 6 gagal. Angka setelahnya belum diukur.
- Backend: 3–4 kegagalan tes yang tidak terkait, belum di-baseline.

## 9. Tips teknis (Windows)

- Heredoc multi-baris di Git Bash sering gagal ("unexpected EOF"): buat berkas dengan tool tulis/edit atau skrip PHP.
- Jangan jalankan `python -` (menggantung menunggu stdin); `php` tersedia untuk skrip transformasi.
- `flutter analyze` / `flutter test` bisa lama; jalankan berkas tes per berkas bila perlu.
- Berkas sementara/skrip taruh di folder scratchpad sesi, bukan di proyek.
- Saat menulis ulang berkas dengan skrip, hati-hati urutan: hapus berkas lama hanya setelah berkas baru terbentuk dan `analyze` bersih.

## 10. Peta berkas penting

- `mobile/ARSITEKTUR.md` — konvensi arsitektur dan status migrasi.
- `mobile/lib/core/hasil.dart` — `Hasil<T>`.
- `mobile/lib/services/layanan_api.dart` — semua pemanggilan HTTP (Dio) + cache.
- `mobile/lib/services/state_pengguna.dart`, `state_alamat.dart` — state global.
- `mobile/lib/fitur/*` — fitur hasil migrasi; `mobile/lib/widgets/*` — komponen bersama; `mobile/lib/models/*` — model (termasuk `lokasi.dart` yang diekspor ulang oleh `services/layanan_lokasi.dart`).
- `backend/app/Support/Media.php`, `backend/config/filesystems.php`, `backend/app/Console/Commands/PindahMediaKeR2Command.php` — penyimpanan R2.
