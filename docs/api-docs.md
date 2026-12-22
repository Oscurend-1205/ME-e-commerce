# Dokumentasi API — ME (Toko Online Pakaian & Aksesori)

**Kelompok 2** · Domain: Pakaian dan Aksesori
**Mata kuliah:** Pemrograman Aplikasi Perangkat Bergerak & Sistem Terdistribusi
**Base URL (emulator Android):** `http://10.0.2.2:8000/api`
**Identitas pelanggan (pengujian):** header `X-Pelanggan-Id: 1` — hanya diterima bila backend memakai `MODE_UTS=true` (lihat Bagian 8). Di luar mode itu gunakan `Authorization: Bearer <token>` dari `POST /api/auth/login`.

> **Catatan untuk tim (hapus sebelum jadi PDF):** isi dokumen ini disusun dari membaca kode di repo (`routes/api.php`, controller, migration, seeder) dan dari hasil pemanggilan sungguhan terhadap kode tersebut di salinan lokal (SQLite, `migrate:fresh --seed`). Nomor pesanan, waktu, dan id pada contoh di Bagian 3 akan berbeda di laptop kalian. **Jalankan ulang kelima panggilan dari Postman di laptop kelompok dan ganti contohnya** agar sesuai dengan basis data kalian saat dikumpulkan.

---

## 1. Diagram Relasi Antartabel

Sumber: `backend/database/migrations/` (seluruh migrasi hingga `2026_12_20`).

```mermaid
erDiagram
    KATEGORI ||--o{ PRODUK : memiliki
    PRODUK ||--|{ VARIAN_PRODUK : "punya varian"
    PRODUK ||--|{ FOTO_PRODUK : "galeri foto"
    PELANGGAN ||--o{ KERANJANG : memiliki
    PELANGGAN ||--o{ PESANAN : membuat
    PELANGGAN ||--o{ ALAMAT_PELANGGAN : "menyimpan"
    PELANGGAN ||--o{ FAVORIT : "menandai"
    PELANGGAN ||--|| DOMPET_ME_PAY : "punya saldo"
    PELANGGAN ||--o{ TRANSAKSI_ME_PAY : "mutasi"
    PELANGGAN ||--o{ PERANGKAT_FCM : "mendaftarkan"
    PRODUK ||--o{ KERANJANG : "dirujuk"
    VARIAN_PRODUK ||--o{ KERANJANG : "dipilih di"
    VARIAN_PRODUK ||--o{ DETAIL_PESANAN : "dibeli sebagai"
    PRODUK ||--o{ DETAIL_PESANAN : "dirujuk"
    PRODUK ||--o{ FAVORIT : "difavoritkan"
    PESANAN ||--|{ DETAIL_PESANAN : berisi
    PESANAN ||--o| ALAMAT_PELANGGAN : "dikirim ke"
    PESANAN ||--o{ TRANSAKSI_ME_PAY : "dibayar via"
    KURIR ||--o{ PESANAN : "mengantar"
    METODE_PEMBAYARAN ||--o{ PESANAN : "dibayar dengan"
    PELANGGAN ||--o| RESET_PASSWORD_PELANGGAN : "meminta kode"
    PELANGGAN ||--o{ PERTEMANAN : "berteman dengan"
    PERTEMANAN ||--o{ PERCAPANAN : "membentuk"
    PERCAPANAN ||--|{ ANGGETA_PERCAPAN : "berisi"
    PERCAPANAN ||--|{ PESAN_CHAT : "berisi"
    PELANGGAN ||--o{ ANGGETA_PERCAPAN : "anggota dari"
    PELANGGAN ||--o{ PESAN_CHAT : "mengirim"

    KATEGORI { int id string nama }
    PRODUK { int id int kategori_id string nama int harga int harga_coret json label bool tersedia text deskripsi string bahan string merek string gambar }
    VARIAN_PRODUK { int id int produk_id string ukuran string warna int stok string sku }
    FOTO_PRODUK { int id int produk_id string berkas int urutan }
    PELANGGAN { int id string kode_profil string nama string email string password string no_telp string foto string api_token datetime api_token_kedaluwarsa datetime dihapus_pada }
    RESET_PASSWORD_PELANGGAN { int id int pelanggan_id string kode_hash datetime kedaluwarsa int percobaan }
    ALAMAT_PELANGGAN { int id int pelanggan_id string label string nama_penerima string telepon text alamat string catatan string kota_id string kota_nama string desa string kecamatan string provinsi_nama string kode_pos decimal latitude decimal longitude bool utama }
    FAVORIT { int id int pelanggan_id int produk_id }
    DOMPET_ME_PAY { int id int pelanggan_id unsignedBigInteger saldo }
    TRANSAKSI_ME_PAY { int id int pelanggan_id int pesanan_id string jenis string arah string status unsignedBigInteger nominal string referensi string metode json payload datetime kedaluwarsa_pada }
    KODE_PROMO { int id string kode string deskripsi string jenis int nilai int maks_diskon int min_belanja int kuota int terpakai bool aktif }
    PERANGKAT_FCM { int id int pelanggan_id string token string platform }
    PERTEMANAN { int id int pengirim_id int penerima_id string status datetime diterima_pada }
    PERCAPANAN { int id string tipe string nama string kunci_pribadi int dibuat_oleh timestamp pesan_terakhir_pada }
    ANGGETA_PERCAPAN { int id int percakapan_id int pelanggan_id string peran unsignedBigInteger terakhir_dibaca_id unsignedBigInteger terakhir_diterima_id }
    PESAN_CHAT { int id int percakapan_id int pengirim_id string jenis text isi string lampiran string nama_lampiran int ukuran_lampiran int produk_id int balas_id json tag datetime dihapus_pada }
    KERANJANG { int id int pelanggan_id int produk_id int varian_id int jumlah }
    KURIR { int id string nama string wilayah int tarif }
    METODE_PEMBAYARAN { int id string kode string nama }
    PESANAN { int id string nomor_pesanan int pelanggan_id int kurir_id int metode_pembayaran_id int alamat_pelanggan_id string nama_penerima string telepon_penerima text alamat text catatan int subtotal int ongkir int biaya_penanganan string kode_promo int diskon int total string status string kunci_idempoten string snap_token string nomor_resi json rute_pemberhentian int indeks_pemberhentian datetime dikirim_pada datetime selesai_pada }
    DETAIL_PESANAN { int id int pesanan_id int produk_id int varian_id string nama_produk string ukuran string warna int harga_satuan int jumlah int subtotal }
    HERO_BANNER { int id string judul string subjudul string tag string koleksi json gambar json gambar_tambahan int urutan bool aktif }
    LOOKBOOK { int id string edisi string judul string subjudul string kutipan text cerita string gambar_utama json galeri int urutan bool aktif }
    PENGATURAN_TOKO { int id string nama_toko string telepon string email text alamat_lengkap string kota_id string nama_kota string nama_kecamatan string provinsi_id string nama_provinsi string kode_pos json kurir_aktif int biaya_penanganan text tentang_kami_md }
```

**Tabel khas domain (Pakaian dan Aksesori): `varian_produk`.** Stok disimpan per kombinasi ukuran × warna, dengan kunci unik `(produk_id, ukuran, warna)`. Tabel `produk` tidak punya kolom stok sendiri; angka `stok` pada respons produk adalah jumlah stok seluruh variannya. Kolom khas domain pada produk adalah `bahan` dan `merek`, ditambah `ukuran` dan `warna` pada varian, serta `harga_coret` dan `label` (`eksklusif`, `populer`, `flash_sale`) untuk katalog.

Tabel `pesanan` memiliki kunci unik `(pelanggan_id, kunci_idempoten)` yang menjadi pagar terakhir terhadap pesanan ganda. Tabel `detail_pesanan` menyalin `nama_produk`, `ukuran`, `warna`, dan `harga_satuan` saat checkout, sehingga riwayat pesanan tidak berubah ketika produk diubah. `alamat_pelanggan_id` mencatat alamat buku yang dipakai (bila ada); `biaya_penanganan`, `kode_promo`, dan `diskon` menyimpan rincian komponen harga.

**Modul pelengkap.** `dompet_me_pay` + `transaksi_me_pay` membentuk buku besar saldo (top up QRIS/VA via Midtrans, pembayaran checkout, refund pembatalan). `kode_promo` menyimpan kupon diskon persen/rupiah dengan kuota dan masa berlaku. `alamat_pelanggan` adalah buku alamat yang `kota_id`-nya dipakai menghitung ongkir RajaOngkir. `pertemanan`, `percakapan`, `anggota_percakapan`, dan `pesan_chat` membentuk chat antar-pelanggan berbasis `kode_profil`; `perangkat_fcm` menyimpan token push notification. `hero_banner`, `lookbook`, dan `pengaturan_toko` mengatur konten etalase dan konfigurasi toko. `foto_produk` menampung galeri foto produk.

---

## 2. Tabel Seluruh Endpoint

Sumber: `backend/routes/api.php`. Seluruh respons memakai pembungkus seragam:

- Sukses: `status` = `"sukses"`, `code`, `message`, `data`.
- Gagal: `status` = `"gagal"`, `code`, `message`, `errors` (berisi pesan per kolom pada 422, selain itu `null`).

| No | Metode & Jalur | Kegunaan | Parameter | Kode status |
|----|----------------|----------|-----------|-------------|
| 1 | POST `/api/auth/register` | Pendaftaran akun pelanggan baru | body: `nama`, `email`, `password` (min. 6), opsional `no_telp` | 201, 422, 429 |
| 2 | POST `/api/auth/login` | Masuk akun dan memperoleh token autentikasi (berlaku 30 hari) | body: `email`, `password` | 200, 401, 422, 429 |
| 3 | POST `/api/auth/google` | Login atau daftar otomatis memakai Google ID Token (diverifikasi ke `oauth2.googleapis.com/tokeninfo`) | body: `id_token` | 200, 401, 422, 429, 503 |
| 4 | POST `/api/auth/lupa-password` | Kirim kode reset 6 digit ke email. Balasan selalu sama, terdaftar atau tidak | body: `email` | 200, 422, 429 |
| 5 | POST `/api/auth/reset-password` | Ganti password memakai kode; semua sesi login lama dicabut | body: `email`, `kode` (6 angka), `password` (min. 8), `password_confirmation` | 200, 422, 429 |
| 6 | GET `/api/auth/me` | Profil pelanggan yang sedang terautentikasi | header `Authorization: Bearer <token>` | 200, 401 |
| 7 | PUT `/api/auth/profil` | Ubah nama lengkap & nomor telepon (email tidak bisa diubah) | body: `nama`, `no_telp` | 200, 401, 422 |
| 8 | POST `/api/auth/foto` | Unggah foto profil (multipart, maks. 5 MB) | field `foto` | 200, 401, 422 |
| 9 | POST `/api/auth/logout` | Keluar dari sesi dan mencabut token aktif | header `Authorization: Bearer <token>` | 200, 401 |
| 10 | DELETE `/api/auth/akun` | Hapus akun sendiri: data pribadi dianonimkan, riwayat pesanan tetap disimpan | header `Authorization: Bearer <token>`; body: `password` | 200, 401, 409 (masih ada pesanan berjalan), 422, 429 |
| 11 | GET `/api/produk` | Daftar produk (tiap item memuat `varian` dan `fotos`) | query `kategori`, `cari` (opsional) | 200 |
| 12 | GET `/api/produk/{id}` | Rincian produk beserta varian | path `id` | 200, 404 |
| 13 | POST `/api/produk` | Tambah produk beserta varian awal | header `X-Admin-Key` (kecuali `MODE_UTS=true`); body: `nama`, `harga`, `kategori`, `bahan`, `merek`, `varian[]` (`ukuran`, `warna`, `stok`); opsional `harga_coret`, `label[]` (`eksklusif`/`populer`/`flash_sale`, maks. 2), `deskripsi`, `tersedia`, `gambar` | 201, 401, 403, 422 |
| 14 | PUT `/api/produk/{id}` | Ubah produk dan varian | header `X-Admin-Key` (kecuali `MODE_UTS=true`); path `id`; body seperti nomor 13, semua opsional (`varian[].id` untuk mengubah varian lama; varian yang tidak dikirim akan dihapus) | 200, 401, 403, 404, 409 (varian yang akan dihapus masih ada di pesanan aktif), 422 |
| 15 | DELETE `/api/produk/{id}` | Hapus produk. Produk yang hanya ada di pesanan `selesai`/`dibatalkan` boleh dihapus; riwayat pesanan tetap utuh karena `detail_pesanan` menyimpan salinan | header `X-Admin-Key` (kecuali `MODE_UTS=true`); path `id` | 200, 401, 403, 404, 409 (masih ada di pesanan aktif) |
| 16 | GET `/api/hero-banners` | Daftar spanduk promo aktif karosel beranda (satu banner dapat punya beberapa gambar) | tidak ada | 200 |
| 17 | GET `/api/banners` | Alias nomor 16 (kompatibilitas klien lama) | tidak ada | 200 |
| 18 | GET `/api/lookbook` | Daftar editorial lookbook aktif | tidak ada | 200 |
| 19 | GET `/api/lookbooks` | Alias nomor 18 | tidak ada | 200 |
| 20 | GET `/api/gambar/{filename}` | Berkas gambar produk dari penyimpanan server/R2 (dengan fallback gambar bawaan) | path `filename` | 200, 404 |
| 21 | GET `/api/chat/lampiran/{filename}` | Berkas lampiran chat (gambar/dokumen) dari storage atau redirect CDN R2 | path `filename` | 200, 302, 404 |
| 22 | GET `/api/keranjang` | Isi keranjang beserta subtotal | header `Authorization: Bearer <token>` atau `X-Pelanggan-Id` (mode UTS) | 200, 401 |
| 23 | POST `/api/keranjang` | Tambah varian ke keranjang | body: `produk_id`, `varian_id`, `jumlah` (≥ 1) | 201, 401, 409 (stok kurang atau produk tidak aktif), 422 |
| 24 | PUT `/api/keranjang/{id}` | Ubah jumlah item | path `id`; body `jumlah` (≥ 1) | 200, 401, 404, 409 (melebihi stok), 422 |
| 25 | DELETE `/api/keranjang/{id}` | Hapus satu item | path `id` | 200, 401, 404 |
| 26 | GET `/api/alamat` | Daftar buku alamat (utama dulu) | login | 200, 401 |
| 27 | POST `/api/alamat` | Tambah alamat (maks. 20 per pelanggan; alamat pertama otomatis utama) | body: `nama_penerima`, `telepon`, `alamat`, `kota_id` (wajib); opsional `label`, `catatan`, `kota_nama`, `desa`, `kecamatan`, `provinsi_nama`, `kode_pos`, `latitude`, `longitude`, `utama` | 201, 401, 422 |
| 28 | PUT `/api/alamat/{id}` | Ubah alamat (semua field opsional; `utama` hanya lewat endpoint 29) | path `id`; body seperti nomor 27 | 200, 401, 404, 422 |
| 29 | PATCH `/api/alamat/{id}/utama` | Jadikan alamat ini satu-satunya alamat utama | path `id` | 200, 401, 404 |
| 30 | DELETE `/api/alamat/{id}` | Hapus alamat; bila yang dihapus utama, alamat pertama menggantikannya | path `id` | 200, 401, 404 |
| 31 | GET `/api/favorit` | Daftar ID produk favorit (`produk_ids`) | login | 200, 401 |
| 32 | POST `/api/favorit/sinkron` | Gabungkan daftar favorit lokal perangkat ke akun (union, bukan timpa) | body: `produk_ids` (array int, maks. 500) | 200, 401, 422 |
| 33 | POST `/api/favorit/{produkId}` | Tambah produk ke favorit (idempoten) | path `produkId` | 201, 401, 404 |
| 34 | DELETE `/api/favorit/{produkId}` | Hapus dari favorit (idempoten) | path `produkId` | 200, 401 |
| 35 | GET `/api/kurir` | Daftar kurir dan tarif wilayah | tidak ada | 200 |
| 36 | GET `/api/metode-pembayaran` | Daftar metode pembayaran (termasuk `me_pay`) | tidak ada | 200 |
| 37 | GET `/api/pengaturan-toko` | Profil toko: asal pengiriman (`kota_id` untuk ongkir), `biaya_penanganan`, `tentang_kami_md` | tidak ada | 200 |
| 38 | POST `/api/ongkir` | Cek ongkir multi-kurir real-time RajaOngkir | body: `origin`, `destination`, `weight`, `courier` | 200, 422, 500 |
| 39 | GET `/api/kota` | Pencarian master wilayah kota/kabupaten | query: `search` (opsional) | 200 |
| 40 | GET `/api/provinsi` | Daftar seluruh provinsi Indonesia | tidak ada | 200 |
| 41 | GET `/api/kecamatan` | Daftar kecamatan berdasarkan ID kota | query: `city_id` (wajib) | 200, 422 |
| 42 | POST `/api/checkout/estimasi` | Menghitung subtotal, diskon promo, ongkir, biaya penanganan, dan total untuk item terpilih tanpa mengubah data | body: `kurir_id`, `item_keranjang_ids`, opsional `alamat_id`, `ongkir_rajaongkir`, `kode_promo` | 200, 401, 409 (item tidak lagi ada), 422 |
| 43 | POST `/api/checkout/promo` | Cek satu kode promo terhadap subtotal item terpilih (tombol "Pakai") | body: `kode_promo`, `item_keranjang_ids` | 200, 401, 422 |
| 44 | POST `/api/checkout` | Buat pesanan dari isi atau item terpilih di keranjang | header `X-Kunci-Idempoten` (wajib); body: `kurir_id`, `metode_pembayaran_id`, opsional `alamat_id` (disarankan) atau `nama`+`alamat` manual, `telepon`, `catatan`, `item_keranjang_ids`, `ongkir_rajaongkir`, `kurir_layanan`, `kode_promo` | 201 (baru), 200 (ulangan dengan kunci sama), 401, 409 (stok kurang/keranjang kosong/saldo ME Pay kurang), 422 |
| 45 | POST `/api/checkout/cod` | Pintasan checkout langsung dengan Bayar di Tempat (COD); `metode_pembayaran_id` diisi server | header `X-Kunci-Idempoten` (wajib); body seperti nomor 44 tanpa `metode_pembayaran_id` | 201, 200 (ulangan), 401, 409, 422 |
| 46 | POST `/api/pesanan/{id}/fallback-cod` | Pengalihan pesanan online gagal/batal ke Bayar di Tempat (COD) | path `id`; body: opsional `alasan` | 200, 401, 403, 404, 409, 422 |
| 47 | GET `/api/pesanan` | Riwayat pesanan, terbaru dulu | login | 200, 401 |
| 48 | GET `/api/pesanan/{id}` | Rincian pesanan beserta item, nomor resi, status retur, dan tautan lacak | path `id` | 200, 401, 403, 404 |
| 49 | PATCH `/api/pesanan/{id}/status` | Ubah status pesanan oleh pelanggan (lihat Bagian 7) | path `id`; body `status` | 200, 401, 403, 404, 409, 422 |
| 50 | GET `/api/pesanan/{id}/retur` | Status retur pesanan; nomor rekening disamarkan (`••••••7890`) | login; path `id` | 200, 401, 403, 404 |
| 51 | POST `/api/pesanan/{id}/retur` | Ajukan retur & refund untuk seluruh pesanan (lihat Bagian 9) | login; path `id`; body: `alasan`, `keterangan`, `nama_bank`, `nomor_rekening`, `nama_pemilik_rekening` | 201, 401, 403, 404, 409, 422 |
| 52 | GET `/api/me-pay` | Saldo ME Pay, batas top up, daftar bank VA, 5 transaksi terakhir | login | 200, 401 |
| 53 | GET `/api/me-pay/riwayat` | Riwayat mutasi saldo (paginasi 20/halaman) | login; query `page` | 200, 401 |
| 54 | POST `/api/me-pay/topup` | Buat tagihan top up saldo via QRIS atau Virtual Account (Midtrans) | body: `nominal` (Rp10.000–2.000.000), `metode` (`qris`/`va`), `bank` (`bca`/`bni`/`bri`, wajib bila `va`) | 201, 401, 422 |
| 55 | GET `/api/me-pay/topup/{referensi}` | Cek status top up (sinkron ke Midtrans; kredit saldo otomatis bila lunas) | login; path `referensi` (mis. `TOPUP-...`) | 200, 401, 404 |
| 56 | POST `/api/payment/callback` | Webhook notifikasi transaksi resmi Midtrans (pesanan toko **dan** top up ME Pay ber-`order_id` awalan `TOPUP-`) | body payload JSON dari Midtrans | 200, 400 |
| 57 | GET `/api/payment/status/{orderId}` | Cek status pembayaran pesanan ke gateway & basis data | path `orderId` = `nomor_pesanan` | 200, 404 |
| 58 | GET `/api/payment/status-midtrans` | Diagnostik konektivitas Midtrans Gateway | tidak ada | 200 |
| 59 | GET `/api/chat/profil` | Profil chat saya: `id`, `kode_profil` (ID yang dibagikan untuk berteman), `nama`, `foto` | login | 200, 401 |
| 60 | GET `/api/chat/cari` | Cari pengguna berdasarkan `kode_profil` beserta status relasi | login; query `kode` (min. 4 karakter) | 200, 401, 404, 422 |
| 61 | GET `/api/chat/teman` | Daftar kontak teman yang sudah diterima | login | 200, 401 |
| 62 | POST `/api/chat/teman` | Kirim permintaan pertemanan via `kode_profil` (rate limit 30/menit). Bila lawan sudah mengirim permintaan, langsung berteman (200) | body: `kode_profil` | 200, 201, 401, 404, 409, 422, 429 |
| 63 | GET `/api/chat/teman/permintaan` | Daftar permintaan pertemanan masuk & keluar (`{masuk, keluar}`) | login | 200, 401 |
| 64 | POST `/api/chat/teman/permintaan/{id}/terima` | Terima permintaan masuk → berteman | login; path `id` | 200, 401, 404 |
| 65 | POST `/api/chat/teman/permintaan/{id}/tolak` | Tolak permintaan masuk | login; path `id` | 200, 401, 404 |
| 66 | DELETE `/api/chat/teman/permintaan/{id}` | Batalkan permintaan yang saya kirim | login; path `id` | 200, 401, 404 |
| 67 | DELETE `/api/chat/teman/{pelangganId}` | Hapus pengguna dari kontak teman | login; path `pelangganId` | 200, 401, 404 |
| 68 | POST `/api/chat/perangkat` | Daftarkan token FCM perangkat untuk push notification | body: `token` | 200, 401, 422 |
| 69 | DELETE `/api/chat/perangkat` | Lepas token FCM saat logout | body: `token` | 200, 401 |
| 70 | GET `/api/chat/ringkasan` | Badge: `permintaan_masuk`, `belum_dibaca`, `permintaan_terbaru`, `pesan_terbaru`. Sekaligus menandai pesan sampai di perangkat | login | 200, 401 |
| 71 | GET `/api/chat/percakapan` | Daftar percakapan pribadi & grup (terbaru dulu, lengkap dengan `pesan_terakhir` & `belum_dibaca`) | login | 200, 401 |
| 72 | POST `/api/chat/percakapan/pribadi` | Buka/buat obrolan pribadi dengan teman (idempoten via `kunci_pribadi`) | body: `teman_id` | 200, 401, 403 |
| 73 | POST `/api/chat/percakapan/grup` | Buat grup; pembuat jadi `admin`, anggota wajib teman (maks. 50 anggota) | body: `nama`, `anggota_ids` | 201, 401, 422 |
| 74 | GET `/api/chat/percakapan/{id}` | Detail percakapan + daftar anggota + peran saya | login; path `id` | 200, 401, 404 |
| 75 | GET `/api/chat/percakapan/{id}/pesan` | Ambil pesan: `?setelah_id=N` (polling pesan baru, maks. 100) atau `?sebelum_id=N` (riwayat lama, 50 per halaman). Sekaligus menandai terbaca | login; path `id` | 200, 401, 404 |
| 76 | POST `/api/chat/percakapan/{id}/pesan` | Kirim pesan `jenis`: `teks` (maks. 2000 karakter), `gambar` (file ≤8 MB), `dokumen` (pdf/office/zip ≤10 MB), `produk` (`produk_id`). Opsional `balas_id`, `tag_ids` (mention @) | login; multipart/form-data | 201, 401, 403, 404, 422 |
| 77 | POST `/api/chat/percakapan/{id}/anggota` | Tambah anggota ke grup (khusus admin; hanya dari teman admin) | body: `anggota_ids` | 200, 401, 403, 404, 422 |
| 78 | POST `/api/chat/percakapan/{id}/keluar` | Keluar dari grup; admin terakhir yang keluar mewariskan admin ke anggota pertama; grup kosong dihapus | login; path `id` | 200, 401, 404 |
| 79 | GET `/api/chat/percakapan/{id}/status` | `mengetik` (siapa yang mengetik), `diterima_semua_id`, `dibaca_semua_id`, status per anggota, `dihapus_ids` | login; path `id` | 200, 401, 404 |
| 80 | POST `/api/chat/percakapan/{id}/mengetik` | Tandai sedang mengetik (berlaku ±6 detik di cache) | login; path `id` | 200, 401, 404 |
| 81 | DELETE `/api/chat/percakapan/{id}/pesan/{pesanId}` | Hapus pesan untuk semua anggota (pengirim, atau admin grup untuk grup) | login; path `id`, `pesanId` | 200, 401, 403, 404 |
| 82 | POST `/api/chat/percakapan/{id}/admin` | Angkat anggota menjadi admin grup (khusus admin) | body: `anggota_id` | 200, 401, 403, 404, 422 |
| 83 | POST `/api/chat/percakapan/{id}/profil` | Ubah nama/foto/latar grup (khusus admin; multipart: `nama`, `foto`, `latar`, `hapus_foto`, `hapus_latar`) | login; multipart/form-data | 200, 401, 403, 404, 422 |

Endpoint wajib PRD tetap terpenuhi; nomor 16–21, 26–34, 42–43, 52–83 adalah pengembangan di luar 14 endpoint wajib. Klien lama tetap didukung lewat alias `/api/banners` dan `/api/lookbooks`.

Arti kode status pada sistem ini:

- **401** — belum login, token salah, atau token sudah kedaluwarsa. Aplikasi menghapus sesi lokal dan meminta login ulang.
- **403** — sudah login tetapi tidak berhak: pesanan milik pelanggan lain, status pesanan yang hanya boleh diatur sistem/admin, atau tulis produk tanpa `X-Admin-Key`.
- **404** — sumber daya tidak ditemukan. Aplikasi menampilkan keadaan kosong, bukan dialog galat teknis.
- **409** — permintaan bertentangan dengan keadaan server: stok varian kurang, keranjang kosong saat checkout, hapus produk yang masih ada di pesanan aktif, atau perpindahan status tidak sah. Pesan dari server ditampilkan apa adanya.
- **422** — validasi gagal. `errors` memuat pesan per kolom (contoh: `errors.alamat`).
- **429** — terlalu banyak permintaan (rate limit). Header `Retry-After` berisi detik tunggu. Batas: login 5/menit per email+IP, daftar 5/jam per IP, lupa password 3/10 menit per email, API umum 120/menit.
- **500** — galat server. Aplikasi menampilkan pesan umum dengan tombol coba lagi.

---

## 3. Contoh Permintaan dan Balasan Nyata

Semua permintaan memakai header `Accept: application/json`, `Content-Type: application/json`, dan `X-Pelanggan-Id: 1`. Data awal berasal dari seeder (`php artisan migrate --seed`).

### 3.1 Daftar produk — `GET /api/produk?cari=Kaos`

Permintaan: `GET http://10.0.2.2:8000/api/produk?cari=Kaos`

Kode status: **200**

```json
{
  "status": "sukses",
  "code": "200",
  "message": "Daftar produk berhasil diambil",
  "data": [
    {
      "id": 1,
      "nama": "Kaos Polos Oversize Cotton Combed",
      "harga": 89000,
      "kategori": "Pakaian",
      "stok": 66,
      "tersedia": true,
      "deskripsi": "Kaos potongan oversize berbahan 100% katun combed 24s yang sejuk, tebal, dan menyerap keringat dengan baik.",
      "bahan": "Katun Combed 24s",
      "merek": "ME Basics",
      "gambar": "1.jpg",
      "gambar_url": "http://127.0.0.1:8765/api/gambar/1.jpg"
    }
  ]
}
```

`stok` = jumlah stok seluruh varian produk setelah pengurangan pesanan contoh (13 + 20 + 0 + 12 + 8 + 13 = 66). Item keranjang contoh tidak mengurangi stok. `deskripsi` boleh `null`.

### 3.2 Tambah ke keranjang — `POST /api/keranjang`

Permintaan (varian id 4 = ukuran M, warna Putih):

```json
{ "produk_id": 1, "varian_id": 4, "jumlah": 2 }
```

Balasan sukses:

Kode status: **201**

```json
{
  "status": "sukses",
  "code": "201",
  "message": "Item berhasil ditambahkan ke keranjang.",
  "data": {
    "id": 2,
    "produk_id": 1,
    "varian_id": 4,
    "nama_produk": "Kaos Polos Oversize Cotton Combed",
    "ukuran": "M",
    "warna": "Putih",
    "harga_satuan": 89000,
    "jumlah": 2,
    "subtotal_item": 178000,
    "gambar": "1.jpg"
  }
}
```

Menambahkan, mengubah, atau menghapus item keranjang tidak mengurangi atau mengembalikan stok. Server hanya menolak jumlah keranjang yang sudah melebihi stok tersedia; stok baru dikurangi saat checkout berhasil.

Permintaan untuk varian yang stoknya nol (varian id 2 = ukuran M, warna Hitam), padahal varian lain pada produk yang sama masih tersedia:

```json
{ "produk_id": 1, "varian_id": 2, "jumlah": 1 }
```

Kode status: **409**

```json
{
  "status": "gagal",
  "code": "409",
  "message": "Stok ukuran M warna Hitam habis.",
  "errors": null
}
```

### 3.3 Lihat keranjang — `GET /api/keranjang`

Kode status: **200**

```json
{
  "status": "sukses",
  "code": "200",
  "message": "Data keranjang berhasil diambil",
  "data": {
    "items": [
      {
        "id": 1,
        "produk_id": 1,
        "varian_id": 3,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "L",
        "warna": "Hitam",
        "harga_satuan": 89000,
        "jumlah": 1,
        "subtotal_item": 89000,
        "gambar": "1.jpg"
      },
      {
        "id": 2,
        "produk_id": 1,
        "varian_id": 4,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "M",
        "warna": "Putih",
        "harga_satuan": 89000,
        "jumlah": 2,
        "subtotal_item": 178000,
        "gambar": "1.jpg"
      }
    ],
    "subtotal": 267000
  }
}
```

`subtotal` dihitung server dari `harga_satuan` × `jumlah` setiap item (89.000 × 1 + 89.000 × 2 = 267.000).

### 3.4 Checkout — `POST /api/checkout`

Sebelum melanjutkan pembayaran, aplikasi meminta estimasi dari server untuk item terpilih dan kurir yang dipilih. Endpoint ini hanya membaca data dan membalas `subtotal`, `ongkir`, serta `total`; Flutter tidak menjumlahkan nilai-nilai tersebut.

Permintaan `POST /api/checkout/estimasi` dengan header `X-Pelanggan-Id: 1`:

```json
{
  "kurir_id": 1,
  "item_keranjang_ids": [3, 5]
}
```

Contoh balasan `200`:

```json
{
  "status": "sukses",
  "code": "200",
  "message": "Estimasi checkout berhasil dihitung",
  "data": {
    "subtotal": 267000,
    "ongkir": 10000,
    "total": 277000
  }
}
```

Angka di atas berasal dari data pesanan contoh; nilai aktual mengikuti harga terkini, item terpilih, dan tarif kurir.

Permintaan, dengan header tambahan `X-Kunci-Idempoten: 5b1d3c1e-7a42-4a8e-9d11-0c6f2f6a9b10`:

```json
{
  "nama": "Budi Santoso",
  "alamat": "Jl. Mawar No. 1, Malang",
  "kurir_id": 1,
  "metode_pembayaran_id": 1,
  "item_keranjang_ids": [3, 5]
}
```

`item_keranjang_ids` berisi ID item keranjang yang dipilih. Hanya item tersebut yang masuk ke pesanan dan dihapus dari keranjang; item lain tetap ada. Jika field tidak dikirim, API tetap memproses seluruh item untuk kompatibilitas klien lama.

Balasan sukses:

Kode status: **201**

```json
{
  "status": "sukses",
  "code": "201",
  "message": "Pesanan berhasil dibuat",
  "data": {
    "id": 4,
    "nomor_pesanan": "ORD-20261108-6YJHCQ",
    "status": "menunggu_pembayaran",
    "subtotal": 267000,
    "ongkir": 10000,
    "total": 277000,
    "nama_penerima": "Budi Santoso",
    "alamat": "Jl. Mawar No. 1, Malang",
    "nama_kurir": "JNE Reguler - Dalam Kota (Jabodetabek)",
    "metode_pembayaran": "Tunai di Tempat (COD)",
    "created_at": "2026-11-08 04:07:11",
    "nomor_resi": null,
    "url_lacak": null,
    "dikirim_pada": null,
    "detail": [
      {
        "id": 4,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "L",
        "warna": "Hitam",
        "harga_satuan": 89000,
        "jumlah": 1,
        "subtotal": 89000,
        "gambar": "1.jpg"
      },
      {
        "id": 5,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "M",
        "warna": "Putih",
        "harga_satuan": 89000,
        "jumlah": 2,
        "subtotal": 178000,
        "gambar": "1.jpg"
      }
    ]
  }
}
```

Mengirim ulang permintaan yang sama dengan kunci yang sama menghasilkan kode 200 dan pesanan yang sama (nomor pesanan identik), stok tidak berkurang dua kali, dan tidak ada pesanan kedua.

### 3.5 Rincian pesanan — `GET /api/pesanan/4`

Kode status: **200**

```json
{
  "status": "sukses",
  "code": "200",
  "message": "Rincian pesanan berhasil diambil",
  "data": {
    "id": 4,
    "nomor_pesanan": "ORD-20261108-6YJHCQ",
    "status": "menunggu_pembayaran",
    "subtotal": 267000,
    "ongkir": 10000,
    "total": 277000,
    "nama_penerima": "Budi Santoso",
    "alamat": "Jl. Mawar No. 1, Malang",
    "nama_kurir": "JNE Reguler - Dalam Kota (Jabodetabek)",
    "metode_pembayaran": "Tunai di Tempat (COD)",
    "created_at": "2026-11-08 04:07:11",
    "nomor_resi": null,
    "url_lacak": null,
    "dikirim_pada": null,
    "detail": [
      {
        "id": 4,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "L",
        "warna": "Hitam",
        "harga_satuan": 89000,
        "jumlah": 1,
        "subtotal": 89000,
        "gambar": "1.jpg"
      },
      {
        "id": 5,
        "nama_produk": "Kaos Polos Oversize Cotton Combed",
        "ukuran": "M",
        "warna": "Putih",
        "harga_satuan": 89000,
        "jumlah": 2,
        "subtotal": 178000,
        "gambar": "1.jpg"
      }
    ]
  }
}
```

Setelah admin menekan **Kirim ke Kurir** di panel Filament (nomor resi wajib diisi), status menjadi `dikirim` dan ketiga kolom terisi, misalnya `"nomor_resi": "JNE0012345678"`, `"url_lacak": "https://cekresi.com/?noresi=JNE0012345678"`, `"dikirim_pada": "2026-12-02 10:00:00"`. Aplikasi menampilkan resi dengan tombol salin dan **LACAK**.

---

## 4. Cara Server Menghitung Subtotal, Ongkos Kirim, dan Total

Semua perhitungan dilakukan di Laravel; Flutter hanya menampilkan hasilnya.

- **Subtotal** = jumlah dari (`harga` produk saat checkout × `jumlah`) untuk setiap item keranjang pelanggan. Pada `GET /api/keranjang` perhitungan yang sama dipakai untuk menampilkan subtotal sementara.
- **Ongkos kirim** = nilai `tarif` pada baris tabel `kurir` yang dipilih pembeli (`kurir_id`). Tarifnya tetap per kurir/wilayah, bukan dihitung dari berat atau jarak. Data seeder: JNE Reguler / Dalam Kota Rp10.000, SiCepat Kilat / Luar Kota Rp20.000, J&T Express / Luar Pulau Rp35.000. Mengganti kurir mengubah ongkos kirim dan total.
- **Total** = subtotal + ongkos kirim. Pada contoh 3.4: 267.000 + 10.000 = 277.000.

Ketiga nilai disimpan pada kolom `subtotal`, `ongkir`, dan `total` tabel `pesanan`, sedangkan rincian per item (termasuk `harga_satuan`) disimpan di `detail_pesanan`. Karena harga disalin saat checkout, pesanan lama tidak berubah ketika harga produk diubah kemudian.

---

## 5. Aturan Bisnis Khas Domain dan Kode Status Penolakan

**Aturan:** stok dikurangi pada tingkat varian (ukuran × warna). Varian yang stoknya habis tidak dapat dipesan, meskipun varian lain pada produk yang sama atau produk itu sendiri masih tersedia.

**Kode status penolakan: 409 Conflict**, dengan pesan dari server, mis. `"Stok ukuran M warna Hitam habis."`

Penolakan dilakukan server di tiga titik:

1. `KeranjangController::store` (POST `/api/keranjang`) — menolak produk yang tidak aktif (`tersedia = false`), varian yang stoknya nol, dan jumlah gabungan item varian yang melebihi stok. Validasi ini tidak mengurangi stok.
2. `KeranjangController::update` (PUT `/api/keranjang/{id}`) — menolak jumlah gabungan baru yang melebihi stok, tanpa mengubah stok.
3. `CheckoutController::store` (POST `/api/checkout`) — mengunci baris varian, menghitung jumlah pesanan per varian, memeriksa stok, lalu mengurangi stok bersama penyimpanan pesanan dan pengosongan keranjang di dalam satu transaksi. Jika stok kurang, transaksi dibatalkan penuh dan server membalas 409.

Pembatalan pesanan (`dibatalkan`) mengembalikan stok varian di dalam transaksi yang sama.

---

## 6. Cara Kerja Header `X-Kunci-Idempoten`

1. Flutter membuat satu nilai acak (UUID v4) untuk percobaan checkout dan mengirimnya pada header `X-Kunci-Idempoten`. Nilai yang sama dipakai ulang bila pengguna menekan tombol coba lagi.
2. Server menolak permintaan tanpa header ini dengan 422.
3. Server mencari pesanan milik pelanggan tersebut dengan kunci yang sama. Jika ada, server membalas pesanan itu dengan kode 200 dan **tidak** membuat pesanan baru maupun mengurangi stok lagi.
4. Jika belum ada, server menjalankan seluruh proses dalam satu transaksi basis data: mengunci item keranjang yang dipilih dan baris varian (`lockForUpdate`, diurutkan menurut id untuk mencegah deadlock), memeriksa dan mengurangi stok, menyimpan pesanan beserta kunci idempoten dan detailnya, lalu menghapus hanya item terpilih dari keranjang. Tanpa ID terpilih, API memproses seluruh isi keranjang. Kegagalan di langkah mana pun membatalkan seluruh perubahan. Menaruh barang di keranjang tidak mencadangkan atau mengurangi stok.
5. Kunci unik `(pelanggan_id, kunci_idempoten)` pada tabel `pesanan` menjadi pagar terakhir di tingkat basis data.

Skenario yang dilindungi: balasan 201 tidak sampai karena jaringan putus, lalu klien mengulang permintaan dengan kunci yang sama dan memperoleh pesanan yang sama.

---

## 7. Perpindahan Status Pesanan yang Sah

Sumber: `Pesanan::TRANSISI_SAH` (perpindahan sah) dan `PesananController::statusYangBolehDiubahPelanggan()` (hak pelanggan).

| Status saat ini | Dapat berpindah ke |
|---|---|
| `menunggu_pembayaran` | `menunggu_konfirmasi`, `menunggu_verifikasi`, `dibayar`, `dibatalkan` |
| `menunggu_verifikasi` (COD) | `diproses`, `dibatalkan` |
| `menunggu_konfirmasi` | `dibayar`, `diproses`, `dibatalkan` |
| `dibayar` | `diproses` |
| `diproses` | `dikirim`, `dibatalkan` |
| `dikirim` | `selesai`, `dibatalkan` |
| `selesai`, `dibatalkan` | tidak ada (status akhir) |

**Siapa yang boleh memindahkan status.** Lewat `PATCH /api/pesanan/{id}/status`, pelanggan hanya boleh meminta `menunggu_konfirmasi`, `dibatalkan` (sebelum diproses admin), dan `selesai` (saat `dikirim`). Permintaan status lain dibalas **403**. Status `dibayar` hanya ditetapkan oleh Midtrans (callback atau `GET /api/payment/status/{orderId}`), kecuali pada mode UTS yang mengizinkan pembayaran simulasi (Bagian 8). Status `menunggu_verifikasi`, `diproses`, dan `dikirim` hanya diatur oleh checkout COD dan admin Filament.

Urutan normal: `menunggu_pembayaran` → `menunggu_konfirmasi` → `dibayar` → `diproses` → `dikirim` → `selesai`. Perpindahan lain, misalnya `selesai` → `diproses`, ditolak dengan **409**:

```json
{
  "status": "gagal",
  "code": "409",
  "message": "Perpindahan status dari 'selesai' ke 'diproses' tidak diizinkan. Status selesai status akhir dan tidak dapat diubah lagi.",
  "errors": null
}
```

---

## 8. Mode UTS dan Keamanan

Ketentuan tugas mewajibkan identitas statis, CRUD produk dari Flutter, dan pembayaran simulasi lewat endpoint. Ketiganya berbahaya di server sungguhan, sehingga dikendalikan satu saklar di `.env` backend (sumber: `App\Support\Keamanan`):

| Perilaku | `MODE_UTS=true` (pengujian) | `MODE_UTS=false` / produksi |
|---|---|---|
| Header `X-Pelanggan-Id` tanpa token | diterima | ditolak 401 |
| POST/PUT/DELETE `/api/produk` | tanpa kunci | wajib `X-Admin-Key` = `KUNCI_API_ADMIN`, selain itu 403 |
| Pelanggan meminta status `dibayar` (tombol SIMULASI) | diizinkan | ditolak 403 |

Bila `APP_ENV=production`, ketiga kelonggaran selalu mati, apa pun isi `.env`. Untuk menampilkan tombol SIMULASI pada APK release, build Flutter dengan `--dart-define=MODE_UTS=true`.

Pengamanan yang selalu aktif: token login disimpan sebagai hash SHA-256 dan berlaku 30 hari, rate limit (kode 429), kode reset password disimpan sebagai hash, berlaku 15 menit, dan hangus setelah 5 kali salah.

---

## 9. Retur, Refund, dan Email Transaksi

**Retur & refund.** Sumber: `ReturController`, `ReturPesanan::TRANSISI_SAH`, panel Filament *Transaksi → Retur & Refund*.

- Retur hanya untuk pesanan berstatus `selesai`, paling lambat 7 hari setelah `selesai_pada`, dan satu kali per pesanan. Retur berlaku untuk seluruh isi pesanan.
- Respons `GET /api/pesanan` dan `GET /api/pesanan/{id}` kini memuat `selesai_pada`, `retur` (objek atau `null`), `retur_tersedia` (boolean), dan `batas_retur`.

| Status retur | Dapat berpindah ke | Oleh | Efek |
|---|---|---|---|
| `diajukan` | `disetujui`, `ditolak` (alasan wajib) | Admin | — |
| `disetujui` | `barang_diterima` | Admin | Stok seluruh item pesanan dikembalikan |
| `barang_diterima` | `dana_dikembalikan` | Admin | Jumlah refund wajib, Rp1 s.d. total pesanan |
| `ditolak`, `dana_dikembalikan` | — (status akhir) | | |

Refund dicatat manual: admin mentransfer ke rekening yang diisi pelanggan, lalu mencatat jumlah dan nomor referensi di Filament. Belum ada refund otomatis lewat API Midtrans.

**Email transaksi.** Sumber: `PesananObserver`, `ReturPesananObserver`, `NotifikasiPesananMail`. Email dikirim otomatis ke pelanggan saat pesanan dibuat, saat status berpindah ke `menunggu_verifikasi`, `dibayar`, `diproses`, `dikirim` (beserta nomor resi dan tautan lacak), `selesai`, `dibatalkan`, dan pada setiap perubahan status retur. Email masuk antrean dan baru dikirim setelah transaksi basis data berhasil, jadi kegagalan SMTP tidak menggagalkan pesanan. Akun yang sudah dihapus tidak dikirimi email. Bila `QUEUE_CONNECTION` bukan `sync`, jalankan `php artisan queue:work`.

---

## Lampiran
- Koleksi Postman: `docs/ME-Kelompok02.postman_collection.json`
