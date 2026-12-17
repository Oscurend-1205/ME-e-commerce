# Arsitektur aplikasi (Clean Architecture, per fitur)

Kode baru ditulis per fitur di `lib/fitur/<nama_fitur>/` dengan tiga lapisan.
Arah ketergantungan: **presentation → domain ← data**. Domain tidak boleh
mengimpor Flutter, Dio, maupun `LayananApi`.

```
lib/
  core/                      # tipe & utilitas lintas fitur (mis. Hasil<T>)
  fitur/<nama_fitur>/
    domain/
      <nama>_repository.dart # kontrak (abstract class)
      usecases/              # satu aturan bisnis per kelas, dipanggil `call()`
    data/
      <nama>_repository_impl.dart  # implementasi: Dio/LayananApi, cache SQLite
    presentation/
      <nama>_controller.dart # ChangeNotifier berisi state layar
      halaman_<nama>.dart    # widget; hanya membaca controller
```

## Aturan
- **Dilarang `setState`.** State layar ada di controller (`ChangeNotifier`);
  widget memakai `ListenableBuilder`/`ValueListenableBuilder`. Untuk widget
  kecil yang butuh `State` (controller teks, ticker) gunakan
  `PengendaliTampilan.perbarui`.
- **Tanpa GetX.** HTTP hanya lewat **Dio** (`LayananApi`, `LayananLokasi`).
- Repositori mengembalikan `Hasil<T>` (`Sukses`/`Gagal`), bukan melempar
  galat jaringan ke UI.
- Dependensi disuntik lewat konstruktor (bawaan = implementasi nyata), sehingga
  tes memakai repositori palsu tanpa jaringan.
- Offline-first tetap di lapisan data (`BasisDataLokal`, `CacheFoto`).

## Status migrasi
- Selesai (dengan tes): `fitur/bukti_transaksi` (contoh acuan), `fitur/keranjang`, `fitur/riwayat_pesanan`, `fitur/rincian_pesanan`, `fitur/metode_pembayaran`, `fitur/retur`, `fitur/alamat` (buku alamat, form alamat, pemilih destinasi), `fitur/auth` (masuk, daftar, lupa password, lengkapi profil Google), `fitur/checkout` (langkah 1–3), `fitur/beranda`, `fitur/lookbook`, `fitur/produk_admin` (catatan: belum terpasang ke navigasi menu), `fitur/chat`, `fitur/katalog`, `fitur/rincian_produk`, `fitur/pembayaran`, `fitur/akun`, `fitur/notifikasi`, dan `fitur/lacak_pengiriman`.
- Belum: `screens/halaman_splash_animasi.dart`, `main.dart`, dan beberapa widget bersama (`kartu_produk.dart`, `modal_pilih_varian.dart`, `pemilih_varian.dart`, `peta_leaflet_widget.dart`, `peta_rute_pengiriman_widget.dart`) masih memakai `PengendaliTampilan` / pola lama.
