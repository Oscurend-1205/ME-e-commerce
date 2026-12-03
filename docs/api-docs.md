# Dokumentasi API — ME (Toko Online Pakaian & Aksesori)

**Kelompok 2** · Domain: Pakaian dan Aksesori
**Mata kuliah:** Pemrograman Aplikasi Perangkat Bergerak & Sistem Terdistribusi
**Base URL (emulator Android):** `http://10.0.2.2:8000/api`
**Identitas pelanggan (pengujian):** header `X-Pelanggan-Id: 1` — hanya diterima bila backend memakai `MODE_UTS=true` (lihat Bagian 8). Di luar mode itu gunakan `Authorization: Bearer <token>` dari `POST /api/auth/login`.

> **Catatan untuk tim (hapus sebelum jadi PDF):** isi dokumen ini disusun dari membaca kode di repo (`routes/api.php`, controller, migration, seeder) dan dari hasil pemanggilan sungguhan terhadap kode tersebut di salinan lokal (SQLite, `migrate:fresh --seed`). Nomor pesanan, waktu, dan id pada contoh di Bagian 3 akan berbeda di laptop kalian. **Jalankan ulang kelima panggilan dari Postman di laptop kelompok dan ganti contohnya** agar sesuai dengan basis data kalian saat dikumpulkan.

---

## 1. Diagram Relasi Antartabel

Sumber: `backend/database/migrations/2026_11_05_000001` s.d. `000009`.

```mermaid
erDiagram
    KATEGORI ||--o{ PRODUK : memiliki
    PRODUK ||--|{ VARIAN_PRODUK : "punya varian"
    PELANGGAN ||--o{ KERANJANG : memiliki
    PELANGGAN ||--o{ PESANAN : membuat
    PRODUK ||--o{ KERANJANG : "dirujuk"
    VARIAN_PRODUK ||--o{ KERANJANG : "dipilih di"
    VARIAN_PRODUK ||--o{ DETAIL_PESANAN : "dibeli sebagai"
    PRODUK ||--o{ DETAIL_PESANAN : "dirujuk"
    PESANAN ||--|{ DETAIL_PESANAN : berisi
    KURIR ||--o{ PESANAN : "mengantar"
    METODE_PEMBAYARAN ||--o{ PESANAN : "dibayar dengan"
    PELANGGAN ||--o| RESET_PASSWORD_PELANGGAN : "meminta kode"

    KATEGORI { int id string nama }
    PRODUK { int id int kategori_id string nama int harga bool tersedia text deskripsi string bahan string merek string gambar }
    VARIAN_PRODUK { int id int produk_id string ukuran string warna int stok string sku }
    PELANGGAN { int id string nama string email string password string no_telp string api_token datetime api_token_kedaluwarsa datetime dihapus_pada }
    RESET_PASSWORD_PELANGGAN { int id int pelanggan_id string kode_hash datetime kedaluwarsa int percobaan }
    KERANJANG { int id int pelanggan_id int produk_id int varian_id int jumlah }
    KURIR { int id string nama string wilayah int tarif }
    METODE_PEMBAYARAN { int id string kode string nama }
    PESANAN { int id string nomor_pesanan int pelanggan_id int kurir_id int metode_pembayaran_id string nama_penerima text alamat int subtotal int ongkir int total string status string kunci_idempoten string nomor_resi datetime dikirim_pada }
    DETAIL_PESANAN { int id int pesanan_id int produk_id int varian_id string nama_produk string ukuran string warna int harga_satuan int jumlah int subtotal }
```

**Tabel khas domain (Pakaian dan Aksesori): `varian_produk`.** Stok disimpan per kombinasi ukuran × warna, dengan kunci unik `(produk_id, ukuran, warna)`. Tabel `produk` tidak punya kolom stok sendiri; angka `stok` pada respons produk adalah jumlah stok seluruh variannya. Dua kolom khas domain pada produk adalah `bahan` dan `merek`, ditambah `ukuran` dan `warna` pada varian.

Tabel `pesanan` memiliki kunci unik `(pelanggan_id, kunci_idempoten)` yang menjadi pagar terakhir terhadap pesanan ganda. Tabel `detail_pesanan` menyalin `nama_produk`, `ukuran`, `warna`, dan `harga_satuan` saat checkout, sehingga riwayat pesanan tidak berubah ketika produk diubah.

---

## 2. Tabel Seluruh Endpoint

Sumber: `backend/routes/api.php`. Seluruh respons memakai pembungkus seragam:

- Sukses: `status` = `"sukses"`, `code`, `message`, `data`.
- Gagal: `status` = `"gagal"`, `code`, `message`, `errors` (berisi pesan per kolom pada 422, selain itu `null`).

| No | Metode & Jalur | Kegunaan | Parameter | Kode status |
|----|----------------|----------|-----------|-------------|
| 1 | GET `/api/produk` | Daftar produk | query `kategori`, `cari` (opsional) | 200 (tetap 200 bila kosong) |
| 2 | GET `/api/produk/{id}` | Rincian produk beserta varian | path `id` | 200, 404 |
| 3 | POST `/api/produk` | Tambah produk beserta varian awal | header `X-Admin-Key` (kecuali `MODE_UTS=true`); body: `nama`, `harga`, `kategori`, `bahan`, `merek`, `varian[]` (`ukuran`, `warna`, `stok`); opsional `deskripsi`, `tersedia`, `gambar` | 201, 403, 422 |
| 4 | PUT `/api/produk/{id}` | Ubah produk dan varian | header `X-Admin-Key` (kecuali `MODE_UTS=true`); path `id`; body seperti nomor 3, semua opsional (`varian[].id` untuk mengubah varian lama; varian yang tidak dikirim akan dihapus) | 200, 403, 404, 409 (varian yang akan dihapus masih ada di pesanan aktif; seluruh perubahan dibatalkan), 422 |
| 5 | DELETE `/api/produk/{id}` | Hapus produk. Produk yang hanya ada di pesanan `selesai`/`dibatalkan` boleh dihapus; riwayat pesanan tetap utuh karena `detail_pesanan` menyimpan salinan nama, ukuran, warna, dan harga | header `X-Admin-Key` (kecuali `MODE_UTS=true`); path `id` | 200, 403, 404, 409 (masih ada di pesanan aktif) |
| 6 | GET `/api/keranjang` | Isi keranjang beserta subtotal | header `X-Pelanggan-Id` | 200 |
| 7 | POST `/api/keranjang` | Tambah varian ke keranjang | body: `produk_id`, `varian_id`, `jumlah` (≥ 1) | 201, 409 (stok kurang atau produk tidak aktif), 422 |
| 8 | PUT `/api/keranjang/{id}` | Ubah jumlah item | path `id`; body `jumlah` (≥ 1) | 200, 404, 409 (melebihi stok), 422 (nol atau negatif) |
| 9 | DELETE `/api/keranjang/{id}` | Hapus satu item | path `id` | 200, 404 |
| 10 | GET `/api/kurir` | Daftar kurir dan tarif wilayah | tidak ada | 200 |
| 11 | GET `/api/metode-pembayaran` | Daftar metode pembayaran | tidak ada | 200 |
| 12 | POST `/api/checkout/estimasi` | Menghitung subtotal, ongkir, dan total untuk item terpilih tanpa mengubah data | header `X-Pelanggan-Id`; body: `kurir_id`, `item_keranjang_ids` | 200, 409 (item tidak lagi ada), 422 |
| 13 | POST `/api/checkout` | Buat pesanan dari isi atau item terpilih di keranjang | header `X-Kunci-Idempoten` (wajib); body: `nama`, `alamat`, `kurir_id`, `metode_pembayaran_id`, opsional `item_keranjang_ids` (array ID dari `GET /api/keranjang`) | 201 (baru), 200 (ulangan dengan kunci sama), 409 (stok kurang, keranjang kosong, atau item terpilih berubah), 422 |
| 14 | GET `/api/pesanan` | Riwayat pesanan, terbaru dulu | header `X-Pelanggan-Id` | 200 |
| 15 | GET `/api/pesanan/{id}` | Rincian pesanan beserta item, nomor resi, dan tautan lacak | path `id` | 200, 403, 404 |
| 16 | PATCH `/api/pesanan/{id}/status` | Ubah status pesanan oleh pelanggan (lihat Bagian 7) | path `id`; body `status` | 200, 403 (status bukan hak pelanggan), 404, 409 (perpindahan tidak sah), 422 |
| 17 | POST `/api/pesanan/{id}/fallback-cod` | Pengalihan pesanan online gagal/batal ke Bayar di Tempat (COD) | path `id`; body: opsional `alasan` | 200, 404, 409, 422 |
| 18 | GET `/api/gambar/{filename}` | Berkas gambar produk dari penyimpanan server | path `filename` | 200, 404 |
| 19 | POST `/api/auth/register` | Pendaftaran akun pelanggan baru | body: `nama`, `email`, `password`, opsional `no_telp` | 201, 422, 429 |
| 20 | POST `/api/auth/login` | Masuk akun dan memperoleh token autentikasi (berlaku 30 hari, lihat `token_kedaluwarsa`) | body: `email`, `password` | 200, 401, 422, 429 |
| 21 | GET `/api/auth/me` | Profil pelanggan yang sedang terautentikasi | header `Authorization: Bearer <token>` | 200, 401 |
| 22 | POST `/api/auth/logout` | Keluar dari sesi dan mencabut token aktif | header `Authorization: Bearer <token>` | 200, 401 |
| 23 | GET `/api/pengaturan-toko` | Informasi asal pengiriman dan konfigurasi toko | tidak ada | 200 |
| 24 | POST `/api/ongkir` | Cek ongkir multi-kurir real-time RajaOngkir | body: `origin`, `destination`, `weight`, `courier` | 200, 422, 500 |
| 25 | GET `/api/kota` | Pencarian master wilayah kota/kabupaten | query: `search` (opsional) | 200 |
| 26 | GET `/api/provinsi` | Daftar seluruh provinsi Indonesia | tidak ada | 200 |
| 27 | GET `/api/kecamatan` | Daftar kecamatan berdasarkan ID kota | query: `city_id` (wajib) | 200, 422 |
| 28 | POST `/api/payment/callback` | Webhook notifikasi transaksi resmi Midtrans | body payload JSON dari Midtrans | 200, 400 |
| 29 | GET `/api/payment/status/{orderId}` | Cek status pembayaran ke gateway & basis data | path `orderId` | 200, 404 |
| 30 | GET `/api/payment/status-midtrans` | Diagnostik konektivitas Midtrans Gateway | tidak ada | 200 |
| 31 | GET `/api/hero-banners` | Daftar spanduk promo aktif karosel beranda | tidak ada | 200 |
| 32 | GET `/api/banners` | Alias nomor 31 (kompatibilitas klien lama) | tidak ada | 200 |
| 33 | POST `/api/auth/lupa-password` | Kirim kode reset 6 digit ke email. Balasan selalu sama, terdaftar atau tidak | body: `email` | 200, 422, 429 |
| 34 | POST `/api/auth/reset-password` | Ganti password memakai kode; semua sesi login lama dicabut | body: `email`, `kode` (6 angka), `password` (min. 8), `password_confirmation` | 200, 422 (kode salah/kedaluwarsa, sisa percobaan disebut di `message`), 429 |
| 35 | DELETE `/api/auth/akun` | Hapus akun sendiri: data pribadi dianonimkan, riwayat pesanan tetap disimpan | header `Authorization: Bearer <token>`; body: `password` | 200, 401, 409 (masih ada pesanan berjalan), 422 (password salah), 429 |
| 36 | POST `/api/checkout/cod` | Pintasan checkout langsung dengan Bayar di Tempat (COD); `metode_pembayaran_id` diisi server | header `X-Kunci-Idempoten` (wajib); body seperti nomor 13 tanpa `metode_pembayaran_id` | 201, 200 (ulangan), 409, 422 (mis. total melebihi Rp2.500.000) |
| 37 | POST `/api/pesanan/{id}/retur` | Ajukan retur & refund untuk seluruh pesanan (lihat Bagian 9) | header `Authorization: Bearer <token>`; path `id`; body: `alasan` (`ukuran_tidak_sesuai`, `barang_rusak`, `barang_salah`, `tidak_sesuai_deskripsi`, `lainnya`), `keterangan` (10–1000 karakter), `nama_bank`, `nomor_rekening` (6–20 angka), `nama_pemilik_rekening` | 201, 403 (pesanan milik orang lain), 404, 409 (belum `selesai`, lewat 7 hari, atau sudah pernah diretur), 422 |
| 38 | GET `/api/pesanan/{id}/retur` | Status retur pesanan; nomor rekening disamarkan (`••••••7890`) | header `Authorization: Bearer <token>`; path `id` | 200, 403, 404 (pesanan atau retur tidak ada) |

Soal mewajibkan 14 endpoint. Endpoint nomor 11 (`metode-pembayaran`) dan nomor 16 (`gambar`) adalah tambahan kelompok; keduanya ada di kode dan karena itu didokumentasikan di sini.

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
