# DESIGN.md — Sistem Desain Aplikasi

> Dokumen ini adalah **sumber kebenaran tunggal** untuk seluruh tampilan aplikasi Flutter ini.
> Setiap layar baru, setiap widget baru, dan setiap perubahan UI **wajib** mengikuti aturan di sini.
> Jika sebuah kebutuhan tidak tercakup di dokumen ini, tambahkan dulu aturannya ke dokumen ini,
> baru tulis kodenya. Jangan pernah membuat gaya baru secara lokal di dalam satu layar.

---

## 1. Prinsip desain

Gaya aplikasi: **minimal luxury + soft neumorphic + glassmorphism tipis**, dengan satu aksen
"kecerdasan" berupa gradient iridescent.

Tujuh prinsip yang berlaku di seluruh aplikasi:

1. **Terang, tidak datar.** Latar selalu putih kebiruan dengan gradient halus, bukan `Colors.white`
   polos. Kedalaman datang dari gradient dan bayangan lebar, bukan dari garis dan border tebal.
2. **Lengkung besar.** Hampir tidak ada sudut tajam. Pill (`999`) untuk apa pun yang bisa ditekan,
   `20–28` untuk apa pun yang menampung konten.
3. **Kontras hanya pada aksi.** Latar lembut, teks abu, lalu satu elemen hitam pekat yang menunjukkan
   apa yang harus ditekan. Dalam satu layar hanya boleh ada **satu** tombol hitam penuh.
4. **Ruang kosong adalah elemen desain.** Padding horizontal layar selalu `20`. Jangan merapatkan
   konten untuk memuat lebih banyak; lebih baik potong isinya.
5. **Gradient iridescent hanya untuk AI.** Bola/gradient biru-pink hanya dipakai pada fitur yang
   berhubungan dengan asisten AI. Jangan dipakai sebagai dekorasi umum.
6. **Gambar tanpa bingkai keras.** Foto produk dan model ditempatkan di atas latar lembut atau di
   dalam kotak abu sangat terang, tanpa border, tanpa drop shadow tajam.
7. **Gerak adalah identitas aplikasi ini.** Tidak ada perubahan state yang muncul mendadak, dan
   tidak ada dua konteks yang memakai animasi yang sama persis. Aplikasi harus terasa hidup saat
   disentuh, digulir, dan berpindah halaman. Aturan lengkapnya ada di §8 — bagian terpanjang dan
   terpenting dalam dokumen ini.

### Yang tidak boleh dilakukan

- Tidak ada `Colors.grey`, `Colors.blue`, atau warna literal di dalam file layar. Semua warna
  diambil dari `AppColors` / `Theme.of(context)`.
- Tidak ada `Card` bawaan Material dengan `elevation`. Pakai `SoftCard`.
- Tidak ada `AppBar` Material standar dengan garis bawah dan latar solid.
- Tidak ada splash abu-abu Material. Lihat §8.
- Tidak ada `BorderRadius.circular(8)` atau lebih kecil di mana pun.
- Tidak ada ikon berisi (filled) kecuali untuk state aktif/terpilih.

---

## 2. Token warna

Semua nilai di bawah hidup di `lib/theme/app_colors.dart` dan hanya diakses lewat nama tokennya.

> **Keputusan ME (varian hybrid monokrom):** struktur token di bawah dipakai, tetapi nilai netral
> mengikuti identitas hitam-putih ME — `background` `#FAFAFA` (bukan putih kebiruan) dan tint
> latar non-AI memakai gradient netral `#FAFAFA` → `#FFFFFF`. `aiGradient`, `iridescent`, dan
> `tintAI` tetap berlaku **hanya** untuk fitur asisten AI.

### Netral

| Token | Light | Dark | Dipakai untuk |
| --- | --- | --- | --- |
| `background` | `#FAFBFF` | `#0B0C0F` | latar dasar setiap layar |
| `surface` | `#FFFFFF` | `#16181D` | kartu, panel, bottom sheet, tombol lingkaran |
| `surfaceMuted` | `#F2F2F3` | `#20232A` | chip non-aktif, kotak gambar, tombol sekunder |
| `onSurface` | `#111113` | `#F3F4F6` | teks utama, judul, harga |
| `onSurfaceMuted` | `#8B8C8E` | `#9BA0A8` | brand, deskripsi, hint, label nav |
| `divider` | `#ECECEE` | `#2A2E36` | border kartu putih, garis pemisah |

### Aksi

| Token | Light | Dark | Dipakai untuk |
| --- | --- | --- | --- |
| `primary` | `#121212` | `#FFFFFF` | tombol CTA, chip aktif, ukuran terpilih, ikon nav aktif |
| `onPrimary` | `#FFFFFF` | `#111113` | isi di atas `primary` |

> Catatan dark mode: `primary` **dibalik** menjadi putih, sehingga tombol CTA di mode gelap adalah
> pill putih dengan teks hitam. Gradient aksen di bawah **tidak** dibalik.

### Gradient latar (per konteks layar)

| Token | Definisi | Dipakai di |
| --- | --- | --- |
| `tintNeutral` | linear `#FAFBFF` → `#FFFFFF`, top → bottom | layar daftar, keranjang, profil |
| `tintAI` | radial `#DFEBF7` → `#FAFBFF`, center `(0, -0.3)`, radius `1.1` | layar asisten AI |
| `tintProduct` | linear `#E6F2EC` → `#FFFFFF`, top → bottom | bagian atas detail produk |
| `tintWarm` | linear `#F7EFE8` → `#FFFFFF`, top → bottom | halaman promo / editorial |

Semua tint dalam dark mode diganti menjadi gradient dari `#141720` ke `#0B0C0F`, dengan hue
aslinya dipertahankan pada opacity `0.12`.

### Aksen

| Token | Definisi | Aturan pakai |
| --- | --- | --- |
| `aiGradient` | linear topLeft → bottomRight: `#1D54B9`, `#3F8FE8`, `#71CBFF` | FAB asisten, badge AI, progress AI |
| `iridescent` | mesh dari `#AFC8F0`, `#F7C9D0`, `#FFFFFF`, `#8FB6E8`, `#D9C7F0` | bola AI, ikon search di hero |
| `star` | `#F5A623` | bintang rating saja |
| `success` | `#2E9E6B` | konfirmasi, stok tersedia |
| `danger` | `#E4573D` | hapus, error, stok habis |
| `info` | `#3F8FE8` | badge keranjang, notifikasi |

Warna semantik (`success` / `danger` / `info`) **tidak pernah** dipakai sebagai latar penuh satu
blok besar. Hanya untuk teks, ikon, badge kecil, atau border.

---

## 3. Tipografi

Font (keputusan ME): **Playfair Display** untuk `display`, `h1`, `h2` (judul editorial) dan
**DM Sans** untuk semua teks lain, keduanya dibundel offline di `assets/fonts`. Logo di header
memakai aset gambar `assets/images/logo.png`. Tidak ada font lain di aplikasi ini.

| Nama style | Ukuran | Berat | Tinggi baris | Letter spacing | Warna default |
| --- | --- | --- | --- | --- | --- |
| `display` | 34 | w700 | 1.1 | -0.5 | `onSurface` / putih di atas foto |
| `h1` | 28 | w700 | 1.2 | -0.3 | `onSurface` |
| `h2` | 22 | w600 | 1.25 | -0.2 | `onSurface` |
| `title` | 16 | w600 | 1.3 | 0 | `onSurface` |
| `body` | 14 | w400 | 1.5 | 0 | `onSurfaceMuted` |
| `caption` | 12 | w400 | 1.4 | 0 | `onSurfaceMuted` |
| `label` | 11 | w500 | 1.2 | 0.2 | `onSurfaceMuted` |
| `price` | 22 | w700 | 1.2 | -0.3 | `onSurface` |
| `priceSmall` | 16 | w700 | 1.2 | -0.2 | `onSurface` |

Aturan:

- Maksimal **tiga** level tipografi terlihat dalam satu blok konten.
- Judul layar selalu `h2` kalau ada di app bar, `h1` kalau berdiri sendiri di tengah layar.
- Harga **selalu** memakai `price` atau `priceSmall`, tidak pernah `title`.
- Teks sekunder tidak pernah lebih gelap dari `onSurfaceMuted`.
- `maxLines` wajib diisi untuk setiap teks yang panjangnya tidak terkontrol, dengan
  `overflow: TextOverflow.ellipsis`.

---

## 4. Bentuk, jarak, dan bayangan

### Radius

| Elemen | Radius |
| --- | --- |
| chip, tombol pill, input bar, badge | `999` |
| kartu produk, kartu bersarang, kotak gambar | `20` |
| thumbnail, tombol kecil persegi | `16` |
| panel bawah, bottom sheet, hero card, dialog | `28` |
| tombol lingkaran, avatar | `999` |

### Spacing

Skala: **4 / 8 / 12 / 16 / 20 / 24 / 32 / 40**. Tidak ada nilai di luar skala ini.

| Konteks | Nilai |
| --- | --- |
| padding horizontal layar | `20` |
| jarak antar section vertikal | `24` |
| jarak antar elemen dalam satu section | `12` |
| padding dalam kartu | `16` |
| padding dalam panel bawah | `20` |
| jarak antar item list horizontal | `12` |
| jarak dari konten terakhir ke bottom nav | `96` |

### Tinggi elemen

| Elemen | Tinggi |
| --- | --- |
| tombol CTA utama | `58` |
| input bar / search bar | `56` |
| chip kategori | `40` |
| tombol lingkaran header | `44` |
| tombol lingkaran kecil (tambah, kamera) | `36–40` |
| bottom nav | `68` |
| FAB tengah | `56` |

### Bayangan

```dart
// soft — default untuk kartu, panel putih, tombol lingkaran
BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 24, offset: Offset(0, 8))

// lift — panel bawah, bottom nav mengambang, sheet
BoxShadow(color: Colors.black.withOpacity(0.10), blurRadius: 32, offset: Offset(0, 12))

// glow — hanya untuk elemen beraksen aiGradient
BoxShadow(color: Color(0xFF3F8FE8).withOpacity(0.45), blurRadius: 28, spreadRadius: 2)
```

Tidak ada bayangan dengan `blurRadius` di bawah `20`. Dalam dark mode, `soft` dan `lift` diganti
dengan border `1px` warna `divider` dan opacity bayangan diturunkan ke `0.35` dengan warna hitam
pekat.

### Glass

Dipakai hanya untuk elemen yang mengambang **di atas foto**:

```dart
BackdropFilter(
  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
  child: Container(
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.18),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withOpacity(0.30), width: 1),
    ),
  ),
)
```

---

## 5. Struktur layar — berlaku untuk setiap halaman

Setiap layar di aplikasi ini mengikuti kerangka yang sama:

```
Scaffold (extendBody: true, backgroundColor: transparent)
└── Container (decoration: gradient tint sesuai konteks)
    └── SafeArea
        ├── Header        — tinggi 56, padding horizontal 20
        ├── Body          — scrollable, padding horizontal 20, bottom padding 96
        └── (opsional) Panel aksi melekat di bawah
```

### Header

Tiga varian, tidak ada varian lain:

| Varian | Isi | Dipakai di |
| --- | --- | --- |
| **Brand** | logo `assets/images/logo.png` + judul opsional (`h2`) di kiri, tombol aksi di kanan | layar tingkat atas (Home, Jelajah, Pesanan Saya, Akun, Cart) |
| **Navigasi** | tombol back lingkaran kiri, judul `title` di tengah, satu tombol lingkaran kanan | layar detail |
| **Hero** | melebur ke dalam foto: avatar kiri, tombol glass kanan | hanya layar yang punya hero card |

Semua tombol di header adalah lingkaran `44px` berlatar `surface` dengan bayangan `soft`, ikon
outline `20px` warna `onSurface`. Tidak ada `AppBar` Material.

### Body

- Section dipisahkan jarak `24`, bukan `Divider`.
- Judul section memakai `title`, dengan aksi opsional di kanan memakai `caption` warna
  `onSurfaceMuted`.
- List horizontal selalu `padding: EdgeInsets.only(left: 20, right: 20)` dengan
  `clipBehavior: Clip.none` agar bayangan kartu tidak terpotong.
- State kosong: ilustrasi/ikon `64px` warna `surfaceMuted`, judul `title`, satu baris `body`,
  lalu satu tombol pill sekunder.

### Panel aksi bawah

Container `surface`, radius `28` di dua sudut atas, padding `20`, bayangan `lift`, menempel di
bawah dengan `SafeArea(top: false)`. Hanya berisi ringkasan dan satu tombol CTA.

---

## 6. Katalog komponen

Semua komponen tinggal di `lib/widgets/` dan **wajib dipakai ulang**. Membuat variasi lokal dari
komponen ini di dalam file layar tidak diperbolehkan.

Status implementasi (Beranda, 2026-12-16): sudah ada `CircleIconButton`, `CategoryChipBar`
(chip + `SlidingIndicator`), `ProductCard` (+ `HeartButton` Celebrate), `AppSkeleton`, `AppToast`.
Komponen lain di tabel ini belum dibuat.

| Komponen | Deskripsi |
| --- | --- |
| `CategoryChipBar` | Baris `CategoryChip` dengan satu indikator hitam yang meluncur antar chip (§8.5 no. 8). |
| `HeartButton` | Tombol hati dengan crossfade, `pop`, dan cincin menyebar (§8.5 no. 4, §8.7). |
| `AppScaffold` | Kerangka §5: menerima `tint`, `header`, `body`, `bottomPanel`. Semua layar memakainya. |
| `CircleIconButton` | Lingkaran 44px `surface` + bayangan `soft`, ikon outline. Varian `.glass()` untuk di atas foto. |
| `PrimaryPillButton` | Tombol CTA hitam, tinggi 58, radius 999, label `title` putih + ikon panah opsional. Punya state `loading` yang menyusut jadi lingkaran 58×58 berisi spinner. |
| `SecondaryPillButton` | Sama bentuknya, latar `surfaceMuted`, teks `onSurface`, tanpa bayangan. |
| `SoftCard` | Container `surface`, radius 20, border `1px divider`, padding 16. Pengganti `Card`. |
| `GlassCard` | Varian glass dari `SoftCard`, hanya di atas foto. |
| `CategoryChip` | Pill tinggi 40. Aktif `primary`/`onPrimary`, non-aktif `surfaceMuted`/`onSurface`. Transisi `AnimatedContainer` 200ms. |
| `SuggestionChip` | Pill `surface` dengan border `divider`, teks `body`. Dipakai untuk saran AI dan filter sekunder. |
| `ProductCard` | Kartu produk: kotak gambar `surfaceMuted` radius 20 aspect 1:1.2, badge rating pill putih kiri-atas, ikon hati kanan-atas, lalu nama (`title`), brand (`caption`), harga (`priceSmall`) dan tombol `+` lingkaran 36 di kanan. |
| `RatingPill` | Pill putih kecil: bintang `star` 12px + angka `label`. |
| `QuantityStepper` | Kapsul `surfaceMuted`: tombol `−`, angka `title`, lalu tombol `+` lingkaran `primary` menonjol di ujung. |
| `SizeSelector` | Baris lingkaran 44px `surfaceMuted`; terpilih jadi `primary`/`onPrimary` dengan `AnimatedContainer` 180ms. |
| `SearchField` | Pill tinggi 56. Varian `.glass()` untuk di dalam hero, varian `surface` untuk di layar biasa. Trailing slot untuk `AiOrb` kecil. |
| `AiOrb` | Bola iridescent. Parameter `size`. Gradient ber-blur + highlight putih + halo. Animasi rotasi 20 detik dan breathing scale. |
| `FloatingBottomNav` | Bar mengambang §7. |
| `AppEmptyState` | State kosong standar. |
| `AppSkeleton` | Placeholder shimmer berbentuk sama dengan konten aslinya. |
| `AppToast` | Pill umpan balik yang turun dari atas (§8.10). Pengganti `SnackBar`. |

Komponen gerak di `lib/motion/` — dipakai di mana-mana, tidak pernah ditulis ulang di layar:

| Komponen | Deskripsi |
| --- | --- |
| `PressableScale` | Reaksi sentuh dengan varian per jenis elemen (§8.3). |
| `FadeSlideIn` | Animasi masuk satu elemen, dengan arah dan jarak yang bisa diatur. |
| `StaggerGroup` | Menghitung delay bertingkat untuk anak-anaknya secara otomatis. |
| `MorphButton` | Tombol yang menyusut jadi spinner lalu centang (§8.5 no. 1). |
| `AnimatedCounter` | Angka yang bergeser naik/turun saat berubah. |
| `SlidingIndicator` | Indikator yang berpindah antar chip/tab dengan satu animasi. |
| `FlyToCartOverlay` | Foto produk yang terbang ke ikon keranjang (§8.7). |
| `BounceBadge` | Badge angka dengan animasi `pop` saat nilainya bertambah. |
| `ParallaxHeader` | Hero dengan parallax dan overlay yang menguat saat digulir. |
| `CenterScaleList` | List horizontal yang membesarkan item di tengah viewport. |
| `AiOrbPainter` | Penggambar bola iridescent beserta animasi ambient-nya. |
| `Motion` | Helper global: skala durasi, baca `disableAnimations`, matikan ambient. |

Komponen baru boleh ditambahkan, tetapi harus didaftarkan di tabel ini terlebih dahulu.

---

## 7. Navigasi

### Bottom nav

Satu-satunya navigasi utama. Container `margin: 16`, tinggi `68`, radius `999`, latar `surface`
dengan `BackdropFilter` blur 20 dan bayangan `lift`.

Lima slot, urutan tetap: **Home · Cart · [FAB] · Favourite · Profile**.

- Item: ikon outline `22px` + label `label` di bawahnya.
- Item aktif: ikon dibungkus lingkaran `44px` warna `primary` dengan ikon `onPrimary`; label tetap
  terbaca di bawahnya.
- Cart membawa badge angka: lingkaran `18px` warna `info`, teks putih `10 w600`, di pojok kanan atas
  ikon. Badge bertambah dengan animasi bounce (`scale 1 → 1.3 → 1`, 400ms, `elasticOut`).
- FAB tengah: lingkaran `56px` yang naik `18px` di atas bar. Isi `aiGradient` + highlight putih
  radial di kiri-atas supaya terlihat seperti bola mengilap, ikon sparkle putih, bayangan `glow`.
  Saat idle berdenyut halus (`scale 1.0 → 1.06`, 1600ms, `reverse`). Menekannya membuka layar
  asisten AI.

Bottom nav tampil di layar tingkat atas, dan disembunyikan di layar detail, checkout, dan form.

### Transisi halaman

- Antar tab: tanpa transisi halaman, hanya `AnimatedSwitcher` fade 250ms pada body.
- Ke layar detail: **fade-through 350ms** (`PageRouteBuilder` kustom), bukan slide Material.
- Foto produk ikut berpindah dengan `Hero`, tag `product-<id>`.
- Bottom sheet: radius 28, `isScrollControlled: true`, handle abu `40×4` radius 999 di atas.
- Dialog: `surface`, radius 28, padding 24, dua tombol pill bertumpuk vertikal (primer di atas).

---

## 8. Sistem gerak

Gerak adalah pembeda utama aplikasi ini. Target rasanya: **setiap layar punya satu momen gerak
yang berbeda dari layar lain**, sehingga pengguna yang menjelajah aplikasi terus menemukan hal
baru — tanpa pernah merasa ditunggui oleh animasi.

### 8.1 Token gerak

Semua durasi dan kurva hidup di `lib/motion/motion_tokens.dart`. Tidak ada angka durasi literal
di file layar.

| Token | Durasi | Dipakai untuk |
| --- | --- | --- |
| `instant` | 90ms | highlight, perubahan warna kecil |
| `tap` | 140ms | tekan dan lepas |
| `quick` | 220ms | pilihan berubah, chip, ikon berganti |
| `base` | 320ms | perubahan bentuk, expand/collapse |
| `page` | 420ms | transisi halaman |
| `reveal` | 520ms | elemen besar masuk, sheet naik |
| `celebrate` | 700ms | konfirmasi, momen sukses |
| `ambient` | 1600–20000ms | animasi berulang tanpa interaksi |

| Kurva | Nilai | Dipakai untuk |
| --- | --- | --- |
| `enter` | `Curves.easeOutCubic` | apa pun yang muncul |
| `exit` | `Curves.easeInCubic` | apa pun yang pergi |
| `morph` | `Curves.easeInOutCubic` | bentuk berubah, tombol menyusut |
| `spring` | `Curves.easeOutBack` | kartu, sheet, pilihan terpilih |
| `pop` | `Curves.elasticOut` | badge, bintang, centang sukses |
| `glide` | `Curves.fastOutSlowIn` | gulir terprogram, carousel |
| `breathe` | `Curves.easeInOutSine` | ambient berulang |

### 8.2 Enam keluarga gerak

Setiap animasi di aplikasi ini harus masuk ke salah satu keluarga berikut. Keluarga menentukan
*rasa*, token menentukan *angka*.

| Keluarga | Rasa | Contoh |
| --- | --- | --- |
| **Respond** | balasan instan atas sentuhan | tekan, tahan, lepas, geser |
| **Reveal** | konten memperkenalkan diri | masuk layar, sheet naik, expand |
| **Transform** | satu benda berubah jadi benda lain | tombol → spinner, mic → kirim, kartu → halaman |
| **Transit** | perpindahan antar tempat | transisi halaman, Hero, ganti tab |
| **Celebrate** | penanda keberhasilan | badge bounce, hati terisi, centang |
| **Ambient** | hidup tanpa diminta | bola AI, FAB berdenyut, shimmer, parallax |

**Aturan keseimbangan:** dalam satu layar boleh ada banyak gerak dari keluarga *Respond* dan
*Reveal*, tetapi hanya **satu** momen *Celebrate* dan maksimal **dua** elemen *Ambient*. Ini yang
menjaga aplikasi terasa kaya tapi tidak berisik.

### 8.3 Respond — reaksi sentuhan

Dibungkus oleh satu widget `PressableScale`, tapi dengan **varian yang berbeda per jenis elemen**
supaya sentuhan tidak terasa seragam:

| Elemen | Reaksi |
| --- | --- |
| tombol CTA | `scale 0.96` + bayangan mengecil dari `lift` ke `soft`, `tap` / `morph` |
| kartu produk | `scale 0.97` + naik `-2px` saat ditahan, turun saat dilepas, `tap` / `spring` |
| chip | `scale 0.94` tanpa perubahan bayangan, `instant` |
| tombol lingkaran | `scale 0.90` + warna latar menggelap 4%, `tap` |
| ikon hati | tidak menyusut — langsung ke animasi *Celebrate* §8.7 |
| item list | `scale 0.98` + overlay `onSurface` opacity `0.03` |

Matikan efek Material: `splashFactory: NoSplash.splashFactory`,
`highlightColor: Colors.transparent`, `hoverColor: Colors.transparent`.

Tambahkan `HapticFeedback.lightImpact()` pada: pilih ukuran, tambah ke keranjang, tekan FAB AI,
dan toggle favorit. Jangan di tempat lain.

### 8.4 Reveal — konten masuk

Variasikan arah dan jenis masuk berdasarkan **peran** elemen, jangan pakai satu pola untuk semua:

| Peran elemen | Animasi masuk |
| --- | --- |
| hero card / foto besar | fade + `scale 1.04 → 1.00`, `reveal` / `enter` |
| judul dan subjudul | slide-up `20px` + fade, `base` / `enter`, delay bertingkat 70ms |
| baris chip kategori | setiap chip masuk dari kanan `slide-x 24px` + fade, delay 40ms per chip |
| kartu dalam list horizontal | slide-x `32px` + fade + `scale 0.96`, delay 60ms per kartu |
| kartu dalam grid | fade + `scale 0.92 → 1.00`, delay mengikuti `(baris × 60) + (kolom × 40)` |
| panel bawah / sheet | slide-up `40px` + fade, `reveal` / `spring` |
| bottom nav | slide-up `80px` + fade, `reveal` / `spring`, dimulai 150ms setelah body |
| bola AI | fade + `scale 0.7 → 1.0` + rotasi `-12° → 0°`, `celebrate` / `spring` |

Helper: `FadeSlideIn(index: n, direction: Axis..., from: Offset..., child: ...)` dan
`StaggerGroup` yang menghitung delay otomatis untuk anak-anaknya.

Batas: maksimal **8 elemen** per layar yang dianimasikan saat masuk. Sisanya muncul langsung.
Animasi masuk **tidak diulang** saat kembali dari layar detail — simpan flag di state.

### 8.5 Transform — satu benda jadi benda lain

Ini keluarga yang paling membuat aplikasi terasa mahal. Yang wajib ada:

1. **Tombol → spinner → centang.** `PrimaryPillButton` menyusut dari lebar penuh menjadi lingkaran
   `58×58` (`base` / `morph`), menampilkan spinner, lalu spinner berganti ikon centang dengan
   `pop`, lalu melebar kembali. Satu `AnimatedContainer` + `AnimatedSwitcher`.
2. **Mic → kirim.** Saat pengguna mulai mengetik di input AI, tombol mic berputar `90°` sambil
   fade, berganti jadi ikon panah-atas yang masuk dengan `pop`. `AnimatedSwitcher` dengan
   `transitionBuilder` berisi `RotationTransition` + `ScaleTransition`.
3. **Kartu → halaman detail.** Kartu produk mengembang menjadi halaman detail. Pakai
   `Hero` untuk fotonya dan `flightShuttleBuilder` kustom agar radius kotak gambar berubah dari
   `20` ke `0` selama penerbangan.
4. **Ikon hati.** Outline → terisi lewat `AnimatedCrossFade` plus `scale 1 → 1.35 → 1` (`pop`).
5. **Stepper kuantitas.** Angka berganti dengan `AnimatedSwitcher` yang menggeser angka lama ke
   atas dan angka baru dari bawah (`SlideTransition` + `FadeTransition`), bukan ganti mendadak.
6. **Harga berubah.** Saat kuantitas berubah, total harga memakai `TweenAnimationBuilder<double>`
   yang menghitung naik/turun selama `base`.
7. **Thumbnail → foto utama.** Foto utama berganti dengan crossfade + `scale 1.03 → 1.00`,
   sementara thumbnail terpilih membesar `1.08` dan mendapat border.
8. **Chip filter.** Indikator latar hitam **berpindah** antar chip dengan satu
   `AnimatedPositioned`/`AnimatedAlign`, bukan dua chip yang berganti warna sendiri-sendiri.

### 8.6 Transit — perpindahan

Variasikan transisi berdasarkan **hubungan** antar layar, jangan satu transisi untuk semua:

| Perpindahan | Transisi |
| --- | --- |
| antar tab bottom nav | body di-crossfade `quick` + konten baru slide-up `12px`; tidak ada transisi halaman |
| daftar → detail | fade-through `page` + `Hero` foto + panel bawah naik `40px` dengan delay 120ms |
| mana pun → asisten AI (FAB) | **circular reveal** dari posisi FAB ke seluruh layar, `page` / `glide`, dengan bola AI muncul setelahnya |
| buka filter / pilihan | bottom sheet naik dengan `spring`, latar di belakang menyusut ke `scale 0.96` dan menggelap |
| checkout bertahap | slide horizontal `page` / `glide` dengan indikator langkah yang ikut bergerak |
| kembali (back) | kebalikan dari transisi masuknya, durasi `page × 0.8` |
| tutup sheet dengan geser | mengikuti jari (`DraggableScrollableSheet`), dilepas → `spring` ke posisi terdekat |

Semua dibungkus di `lib/motion/page_transitions.dart` sebagai fungsi bernama:
`fadeThroughRoute()`, `circularRevealRoute(origin)`, `sharedAxisRoute(axis)`, `sheetRoute()`.

### 8.7 Celebrate — momen keberhasilan

Satu per layar, tidak lebih. Harus terasa singkat dan berhadiah:

- **Tambah ke keranjang:** foto produk terbang mengecil ke arah ikon keranjang di bottom nav
  (`AnimatedPositioned` di `Overlay`, `celebrate` / `glide`), lalu badge keranjang bounce
  (`scale 1 → 1.35 → 1`, `pop`) dan ikon keranjang bergetar `±6°` sekali.
- **Favorit:** hati `pop` membesar, dengan lingkaran tipis yang menyebar keluar dan memudar
  (`CustomPainter` ring, radius `0 → 28`, opacity `0.5 → 0`).
- **Pesanan berhasil:** centang digambar dengan `CustomPainter` yang menganimasikan panjang garis
  (`PathMetric`), diikuti lingkaran pulse.
- **Rating diberi:** bintang terisi satu per satu dengan delay 80ms, masing-masing `pop`.

Tidak ada confetti. Tidak ada animasi sukses yang memblokir layar lebih dari `celebrate`.

### 8.8 Ambient dan gerak saat menggulir

Maksimal dua elemen ambient per layar.

- **Bola AI** (`AiOrb`): rotasi 20 detik per putaran + breathing `scale 1.00 → 1.05` (`ambient` /
  `breathe`) + gradient yang bergeser perlahan. Saat AI sedang memproses, rotasi dipercepat ke
  6 detik dan halo menyala lebih terang.
- **FAB tengah:** denyut `scale 1.00 → 1.06` 1600ms bolak-balik, plus kilau yang menyapu permukaan
  tiap 4 detik.
- **Shimmer skeleton:** gelombang terang menyapu dari kiri ke kanan, 1200ms, hanya saat memuat.
- **Parallax hero:** saat body digulir, foto hero bergerak `0.4×` kecepatan gulir dan sedikit
  membesar; overlay gelap menguat seiring gulir. Pakai `ScrollController` + `Transform`.
- **Header menyusut:** judul hero mengecil dari `display` ke `title` dan berpindah ke tengah app
  bar saat digulir, lewat `SliverAppBar` kustom dengan interpolasi manual.
- **List horizontal:** kartu yang berada di tengah viewport sedikit lebih besar
  (`scale 1.0` di tengah → `0.94` di tepi), dihitung dari `PageController.page` atau posisi
  `ScrollController`.
- **Bottom nav pintar:** menyembunyikan diri dengan slide-down saat menggulir ke bawah dan muncul
  kembali saat menggulir ke atas, `base` / `morph`.

### 8.9 Loading dan kondisi kosong

- Tidak ada `CircularProgressIndicator` yang berdiri sendiri di tengah layar.
- Daftar memuat dengan `AppSkeleton` berbentuk **sama persis** dengan kartu aslinya, lalu konten
  asli menggantikannya dengan crossfade + `scale 0.98 → 1.00`.
- Aksi memuat lewat state `loading` di tombol (§8.5 no. 1).
- Pull-to-refresh: indikator kustom berupa `AiOrb` kecil yang membesar dan berputar mengikuti
  tarikan jari, bukan `RefreshIndicator` Material.
- State kosong masuk dengan fade + slide-up, dan ikonnya bergerak sekali (`scale` ringan) untuk
  menarik perhatian, lalu diam.
- Error: kartu bergetar horizontal `±8px` dua kali (`quick`), teks error fade-in di bawahnya.

### 8.10 Umpan balik ringan

Ganti `SnackBar` Material dengan `AppToast`: pill `surface` radius `999`, bayangan `lift`, masuk
dari **atas** dengan slide-down + fade (`base` / `spring`), bertahan 2400ms, keluar dengan
slide-up. Berisi ikon kecil + satu baris `title`.

### 8.11 Performa dan aksesibilitas

Variasi gerak tidak boleh menjadi beban:

- Target **60fps**. Uji dengan `flutter run --profile` dan overlay performa.
- Animasikan `transform` dan `opacity`. Hindari menganimasikan `BoxShadow`, `blur`, atau layout
  dalam loop panjang — kalau perlu, gunakan `RepaintBoundary`.
- `BackdropFilter` maksimal **dua** per layar; jangan diletakkan di dalam list yang digulir.
- Setiap `AnimationController` wajib `dispose`. Gunakan `vsync: this` dengan
  `SingleTickerProviderStateMixin` atau `TickerProviderStateMixin`.
- Hormati `MediaQuery.of(context).disableAnimations` dan
  `MediaQuery.of(context).accessibleNavigation`: saat aktif, semua durasi dipangkas menjadi
  `instant`, animasi ambient dimatikan, dan parallax dinonaktifkan. Buat satu helper
  `Motion.of(context).scaled(Duration)` yang mengurus ini secara global — jangan cek manual di
  tiap widget.
- Animasi ambient berhenti saat aplikasi di background (`AppLifecycleState.paused`).

---

## 9. Gambar dan ikon

- **Ikon**: outline, stroke `1.5px`, ukuran `20` (header dan inline) atau `22` (bottom nav).
  Ikon berisi hanya untuk state aktif (hati tersimpan, nav terpilih). Satu set ikon saja untuk
  seluruh aplikasi.
- **Foto produk**: latar putih atau abu sangat terang, subjek di tengah, rasio `1:1.2`,
  diletakkan dalam kotak `surfaceMuted` radius 20 tanpa border.
- **Foto editorial / hero**: potret rasio `3:4`, pencahayaan hangat, latar polos. Selalu diberi
  overlay gradient hitam dari transparan (atas) ke `0.45` (bawah) sebelum teks diletakkan di
  atasnya.
- **Avatar**: lingkaran, `40px` di header, `56px` di profil.
- Semua gambar jaringan lewat `cached_network_image` dengan placeholder `AppSkeleton` dan
  `errorWidget` berupa kotak `surfaceMuted` dengan ikon `onSurfaceMuted`.

---

## 10. Struktur file

```
lib/
├── theme/
│   ├── app_colors.dart       // token warna, light + dark
│   ├── app_text_styles.dart  // skala tipografi
│   ├── app_dimens.dart       // radius, spacing, tinggi
│   ├── app_shadows.dart      // soft, lift, glow
│   ├── app_gradients.dart    // tint + aiGradient + iridescent
│   └── app_theme.dart        // ThemeData light & dark
├── widgets/                  // katalog §6, satu file per komponen
├── motion/
│   ├── motion_tokens.dart    // durasi + kurva §8.1
│   ├── motion.dart           // helper global, skala durasi, a11y
│   ├── pressable_scale.dart
│   ├── fade_slide_in.dart
│   ├── stagger_group.dart
│   ├── morph_button.dart
│   ├── animated_counter.dart
│   ├── sliding_indicator.dart
│   ├── fly_to_cart.dart
│   ├── bounce_badge.dart
│   ├── parallax_header.dart
│   ├── center_scale_list.dart
│   └── page_transitions.dart // fadeThrough, circularReveal, sharedAxis, sheet
└── screens/                  // satu folder per fitur
```

Aturan:

- File layar **tidak boleh** mengandung `Color(0x...)`, `TextStyle(...)`, `BoxShadow(...)`,
  atau `BorderRadius.circular(...)` secara langsung. Semuanya diambil dari `theme/`.
- Ukuran mengikuti `MediaQuery`; tinggi layar tidak pernah di-hardcode.
- Setiap `AnimationController` wajib di-`dispose`.
- Kode harus lolos `flutter analyze` tanpa warning.

---

## 11. Checklist sebelum merge

Sebuah layar dianggap selesai hanya jika semua baris berikut terpenuhi:

- [ ] Memakai `AppScaffold` dengan tint yang sesuai konteks.
- [ ] Header memakai salah satu dari tiga varian di §5.
- [ ] Tidak ada warna, ukuran teks, radius, atau bayangan yang ditulis literal di file layar.
- [ ] Hanya ada satu tombol hitam penuh di layar.
- [ ] Semua elemen yang bisa ditekan dibungkus `PressableScale` dengan varian yang sesuai (§8.3).
- [ ] Konten masuk bertingkat dengan arah yang berbeda per peran elemen (§8.4), maksimal 8 elemen.
- [ ] Punya minimal satu gerak dari keluarga *Transform* (§8.5) yang khas untuk layar ini.
- [ ] Transisi masuk dan keluar layar dipilih sesuai hubungan antar layar (§8.6), bukan default.
- [ ] Ada tepat satu momen *Celebrate* (§8.7), dan maksimal dua elemen *Ambient*.
- [ ] Tidak ada durasi atau kurva yang ditulis literal — semuanya dari `motion_tokens.dart`.
- [ ] Animasi masuk tidak terulang saat kembali dari layar lain.
- [ ] Ada state loading (skeleton berbentuk sama), state kosong, dan state error.
- [ ] Semua `AnimationController` di-`dispose`; ambient berhenti saat aplikasi di background.
- [ ] Tetap 60fps di mode profile, dan tetap layak dipakai saat `disableAnimations` aktif.
- [ ] Teks panjang punya `maxLines` + `ellipsis`.
- [ ] Terlihat benar di mode gelap.
- [ ] Terlihat benar pada lebar `360` dan `430`, serta pada `textScaleFactor` `1.3`.
- [ ] Komponen baru sudah didaftarkan di tabel §6.
