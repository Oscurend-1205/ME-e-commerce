import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';
import '../domain/aturan_katalog.dart';
import '../domain/usecases/muat_hero_banner.dart';
import '../domain/usecases/muat_jumlah_item_keranjang.dart';
import '../domain/usecases/muat_produk_katalog.dart';

/// Status layar Katalog (Beranda landing & Jelajah), tanpa setState dan tanpa
/// akses API langsung. Menyimpan juga pengendali UI milik layar (scroll,
/// pager hero banner, kolom teks) agar dibersihkan di satu tempat.
class KatalogController extends ChangeNotifier {
  final bool modeJelajah;
  final String? storyAwal;
  final MuatProdukKatalog _muatProduk;
  final MuatHeroBanner _muatHeroBanner;
  final MuatJumlahItemKeranjang _muatJumlahKeranjang;
  final void Function(int jumlah) _onJumlahKeranjang;

  KatalogController({
    required this.modeJelajah,
    this.storyAwal,
    required MuatProdukKatalog muatProduk,
    required MuatHeroBanner muatHeroBanner,
    required MuatJumlahItemKeranjang muatJumlahKeranjang,
    required void Function(int jumlah) onJumlahKeranjang,
  }) : _muatProduk = muatProduk,
       _muatHeroBanner = muatHeroBanner,
       _muatJumlahKeranjang = muatJumlahKeranjang,
       _onJumlahKeranjang = onJumlahKeranjang {
    final awal = AturanKatalog.pilihanAwal(
      modeJelajah: modeJelajah,
      storyAwal: storyAwal,
    );
    storyTerpilih = awal.story;
    kategoriTerpilih = awal.kategori;
    scrollController.addListener(_tanganiScroll);
  }

  // ---- Status produk ----
  KeadaanMuat keadaan = KeadaanMuat.memuat;
  JenisGalat jenisGalat = JenisGalat.tidakDiketahui;
  String pesanGalat = '';
  List<Produk> daftarProduk = [];

  String? kategoriTerpilih;
  String storyTerpilih = 'Baru Tiba';
  final Set<int> wishlistIds = {};
  bool tampilkanPencarian = false;

  // ---- Hero banner ----
  List<HeroBannerModel> daftarHeroBanner = [];
  int heroBannerIndeks = 0;
  final PageController heroBannerPageController = PageController();

  // ---- Scroll ----
  final ScrollController scrollController = ScrollController();
  final ValueNotifier<double> scrollOffset = ValueNotifier<double>(0);
  bool tampilkanTombolKeAtas = false;

  // ---- Mode tampilan katalog ----
  /// true = grid 2 kolom, false = 1 kolom lookbook editorial.
  bool modeGrid = true;
  String subKategoriWanita = 'SEMUA';
  String subKategoriPria = 'SEMUA';
  String urutan = AturanKatalog.urutanBawaan;

  final TextEditingController cariController = TextEditingController();
  final TextEditingController emailVipController = TextEditingController();

  int _nomorPermintaanProduk = 0;
  String? _kunciAktif;
  Timer? _heroBannerTimer;
  Timer? _autoRetryTimer;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  List<StoryKatalog> get stories =>
      AturanKatalog.stories(modeJelajah: modeJelajah);

  List<Produk> get produkBaruTiba => AturanKatalog.produkBaruTiba(daftarProduk);

  List<Produk> get produkTerfilter => AturanKatalog.filterDanUrut(
    daftarProduk,
    story: storyTerpilih,
    subKategoriWanita: subKategoriWanita,
    subKategoriPria: subKategoriPria,
    urutan: urutan,
  );

  // ---------------------------------------------------------------------------
  // Pemuatan
  // ---------------------------------------------------------------------------

  Future<void> muatData({bool paksa = false}) async {
    // Indikator tarik-untuk-segarkan maksimal 4 detik agar tidak berputar
    // terus; permintaan tetap berjalan di latar belakang.
    await muatProduk(
      paksa: paksa,
    ).timeout(const Duration(seconds: 4), onTimeout: () {});
    if (_dibuang) return;
    unawaited(_muatBadgeKeranjang().catchError((_) {}));
    if (!modeJelajah) {
      unawaited(muatHeroBanner().catchError((_) {}));
    }
  }

  /// Segarkan hanya badge tas (daftar produk tidak dimuat ulang).
  Future<void> muatBadgeKeranjang() => _muatBadgeKeranjang();

  Future<void> _muatBadgeKeranjang() async {
    final hasil = await _muatJumlahKeranjang();
    if (_dibuang) return;
    if (hasil case Sukses(:final data)) _onJumlahKeranjang(data);
  }

  /// Dipanggil saat aplikasi kembali ke latar depan.
  void saatAplikasiDilanjutkan() {
    if (!modeJelajah) muatHeroBanner();
  }

  Future<void> muatHeroBanner() async {
    // Tampilkan banner dari cache lebih dulu agar tidak berkedip.
    if (daftarHeroBanner.isEmpty && _muatHeroBanner.tersimpan.isNotEmpty) {
      daftarHeroBanner = List.of(_muatHeroBanner.tersimpan);
      _kabari();
    }
    final list = await _muatHeroBanner();
    if (_dibuang) return;

    if (list != null) {
      daftarHeroBanner = List.of(list);
      if (heroBannerIndeks >= list.length) {
        heroBannerIndeks = 0;
      }
      _kabari();
      if (heroBannerPageController.hasClients) {
        heroBannerPageController.jumpToPage(heroBannerIndeks);
      }
      _aturTimerHeroBanner();
      return;
    }

    if (daftarHeroBanner.isEmpty) {
      daftarHeroBanner = const [MuatHeroBanner.bawaan];
      _kabari();
    }
    _aturTimerHeroBanner();
  }

  void _aturTimerHeroBanner() {
    _heroBannerTimer?.cancel();
    if (_dibuang || daftarHeroBanner.length <= 1) return;
    _heroBannerTimer = Timer(
      const Duration(milliseconds: 4500),
      _geserHeroBanner,
    );
  }

  Future<void> _geserHeroBanner() async {
    if (_dibuang) return;
    if (!heroBannerPageController.hasClients) {
      _aturTimerHeroBanner();
      return;
    }

    final halamanSaatIni =
        heroBannerPageController.page?.round() ?? heroBannerIndeks;
    final indeksBerikutnya = (halamanSaatIni + 1) % daftarHeroBanner.length;

    try {
      await heroBannerPageController.animateToPage(
        indeksBerikutnya,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
      );
    } finally {
      _aturTimerHeroBanner();
    }
  }

  void setHeroBannerIndeks(int indeks) {
    if (heroBannerIndeks == indeks) return;
    heroBannerIndeks = indeks;
    _kabari();
  }

  void _jadwalkanAutoRetry() {
    if (_dibuang || daftarProduk.isNotEmpty) return;
    if (cariController.text.trim().isNotEmpty) return;
    if (_autoRetryTimer?.isActive ?? false) return;

    _autoRetryTimer = Timer(const Duration(milliseconds: 2500), () {
      if (_dibuang || daftarProduk.isNotEmpty) return;
      muatProduk(paksa: true, senyap: true);
    });
  }

  Future<void> muatProduk({bool paksa = false, bool senyap = false}) async {
    final kategori = AturanKatalog.kategoriServer(
      storyTerpilih,
      kategoriTerpilih,
    );
    final teks = cariController.text.trim();
    final cari = teks.isEmpty ? null : teks;
    final kunci = '${kategori ?? ''}|${(cari ?? '').toLowerCase()}';
    final gantiKonteks = _kunciAktif != kunci;
    _kunciAktif = kunci;

    final nomorPermintaan = ++_nomorPermintaanProduk;

    // Stale-while-revalidate: pakai cache kategori bila ada, atau saring dari
    // cache daftar lengkap di memori agar perpindahan kategori instan sambil
    // tetap menyegarkan data dari server.
    List<Produk>? cache = _muatProduk.tersimpan(kategori: kategori, cari: cari);
    if (cache == null && kategori != null && cari == null) {
      final semua = _muatProduk.tersimpan();
      if (semua != null) {
        final k = kategori.toLowerCase();
        cache = semua
            .where((p) => p.kategori.toLowerCase() == k)
            .toList(growable: false);
      }
    }

    if (cache != null) {
      final awal = AturanKatalog.saringStory(storyTerpilih, cache);
      if (awal.isNotEmpty) _autoRetryTimer?.cancel();
      daftarProduk = awal;
      keadaan = awal.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      _kabari();
    } else if (gantiKonteks || (daftarProduk.isEmpty && !senyap)) {
      if (gantiKonteks) daftarProduk = [];
      keadaan = KeadaanMuat.memuat;
      _kabari();
    }

    try {
      // Batas waktu: request yang menggantung tidak boleh membuat spinner
      // muncul selamanya; berakhir sebagai galat + auto-retry.
      final hasil = await _muatProduk(
        kategori: kategori,
        cari: cari,
        paksa: paksa,
      ).timeout(const Duration(seconds: 15));
      if (_dibuang || nomorPermintaan != _nomorPermintaanProduk) return;

      switch (hasil) {
        case Sukses(:final data):
          final produkList = AturanKatalog.saringStory(storyTerpilih, data);
          _autoRetryTimer?.cancel();
          daftarProduk = produkList;
          keadaan = produkList.isEmpty
              ? KeadaanMuat.kosong
              : KeadaanMuat.berhasil;
          _kabari();
        case Gagal(:final pesan, :final kode):
          if (cache == null) {
            // Galat hanya ditampilkan bila tidak ada data lama untuk
            // ditampilkan, sambil tetap menjadwalkan auto-retry agar data
            // otomatis muncul tanpa refresh manual.
            keadaan = KeadaanMuat.galat;
            jenisGalat = tentukanJenisGalat(kode);
            pesanGalat = pesan;
            _kabari();
            _jadwalkanAutoRetry();
          }
      }
    } catch (e) {
      if (_dibuang || nomorPermintaan != _nomorPermintaanProduk) return;
      if (cache == null) {
        keadaan = KeadaanMuat.galat;
        jenisGalat = JenisGalat.tidakDiketahui;
        pesanGalat = e is TimeoutException
            ? 'Server terlalu lama merespons. Mencoba lagi otomatis...'
            : 'Gagal memuat produk: $e';
        _kabari();
        _jadwalkanAutoRetry();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Pilihan story / kategori
  // ---------------------------------------------------------------------------

  /// Dipanggil saat `storyAwal` widget berubah (tab Jelajah dari tombol lain).
  void saatStoryAwalBerubah(String? storyBaru) {
    if (modeJelajah && storyBaru != null && storyBaru != storyTerpilih) {
      if (storyBaru == 'Semua') {
        storyTerpilih = 'Semua';
        kategoriTerpilih = null;
        _kabari();
        muatProduk();
      } else {
        pilihStoryBerdasarkanLabel(storyBaru);
      }
    }
  }

  void pilihKategori(String? kategori) {
    final pilihan = AturanKatalog.pilihKategori(
      kategori,
      modeJelajah: modeJelajah,
      storySaatIni: storyTerpilih,
    );
    kategoriTerpilih = pilihan.kategori;
    storyTerpilih = pilihan.story;
    _kabari();
    muatProduk();
  }

  void pilihStory(StoryKatalog story) {
    storyTerpilih = story.label;
    kategoriTerpilih = (story.kategori == null || story.kategori == 'Semua')
        ? null
        : story.kategori;
    if (story.label == 'Wanita') {
      subKategoriWanita = 'SEMUA';
    } else if (story.label == 'Pria') {
      subKategoriPria = 'SEMUA';
    }
    _kabari();
    muatProduk();
  }

  void pilihStoryBerdasarkanLabel(String label) {
    final story = AturanKatalog.cariStory(label, modeJelajah: modeJelajah);
    if (story == null || story.label == 'Wanita') {
      // Label tidak dikenal: tampilkan semua produk Jelajah.
      storyTerpilih = 'Semua';
      kategoriTerpilih = null;
      _kabari();
      muatProduk();
      return;
    }
    pilihStory(story);
  }

  // ---------------------------------------------------------------------------
  // Tampilan katalog
  // ---------------------------------------------------------------------------

  void setSubKategoriPria(String chip) {
    subKategoriPria = chip;
    _kabari();
  }

  void resetSubKategori({required bool isPria}) {
    if (isPria) {
      subKategoriPria = 'SEMUA';
    } else {
      subKategoriWanita = 'SEMUA';
    }
    _kabari();
  }

  void setUrutan(String baru) {
    urutan = baru;
    _kabari();
  }

  void setModeGrid(bool grid) {
    modeGrid = grid;
    _kabari();
  }

  void bukaPencarian() {
    tampilkanPencarian = true;
    _kabari();
  }

  void tutupPencarian() {
    cariController.clear();
    tampilkanPencarian = false;
    muatProduk();
    _kabari();
  }

  /// Ubah wishlist lokal; true bila produk baru ditambahkan.
  bool toggleWishlist(int produkId) {
    final ditambah = !wishlistIds.contains(produkId);
    if (ditambah) {
      wishlistIds.add(produkId);
    } else {
      wishlistIds.remove(produkId);
    }
    _kabari();
    return ditambah;
  }

  void _tanganiScroll() {
    if (_dibuang || !scrollController.hasClients) return;
    final offset = scrollController.offset;
    scrollOffset.value = offset;

    final tampilTombol = offset > 400;
    if (tampilTombol != tampilkanTombolKeAtas) {
      tampilkanTombolKeAtas = tampilTombol;
      _kabari();
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    _heroBannerTimer?.cancel();
    _autoRetryTimer?.cancel();
    heroBannerPageController.dispose();
    scrollController.removeListener(_tanganiScroll);
    scrollController.dispose();
    scrollOffset.dispose();
    cariController.dispose();
    emailVipController.dispose();
    super.dispose();
  }
}
