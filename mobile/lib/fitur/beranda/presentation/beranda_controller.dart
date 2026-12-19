import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/hasil.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';
import '../../../motion/motion_tokens.dart';
import '../domain/aturan_beranda.dart';
import '../domain/beranda_repository.dart';
import '../domain/usecases/muat_banner_beranda.dart';
import '../domain/usecases/muat_produk_baru.dart';
import '../domain/usecases/sinkronkan_keranjang_beranda.dart';
import '../domain/usecases/tambah_ke_tas.dart';
import '../domain/usecases/toggle_favorit.dart';

enum StatusBaruTiba { memuat, berhasil, kosong, galat }

/// State & aksi layar Beranda: banner hero (auto-slide), rail "Baru tiba",
/// favorit, dan tambah ke tas. Widget hanya membaca properti di sini.
class BerandaController extends ChangeNotifier {
  /// Batas maksimal indikator memuat/refresh tampil.
  static const Duration batasBuffer = Duration(seconds: 3);

  /// Percobaan ulang otomatis bila daftar "Baru tiba" belum terisi.
  static const int batasUlang = 5;
  static const Duration jedaUlang = Duration(seconds: 2);

  final BerandaRepository repositori;

  /// Apakah animasi ambient (auto-slide) boleh jalan; diinjeksi dari UI.
  final bool Function() ambientAktif;

  final MuatBannerBeranda _muatBanner;
  final MuatProdukBaru _muatProdukBaru;
  final ToggleFavorit _toggleFavorit;
  final TambahKeTas _tambahKeTas;
  final SinkronkanKeranjangBeranda _sinkronkan;

  BerandaController({required this.repositori, required this.ambientAktif})
    : _muatBanner = MuatBannerBeranda(repositori),
      _muatProdukBaru = MuatProdukBaru(repositori),
      _toggleFavorit = ToggleFavorit(repositori),
      _tambahKeTas = TambahKeTas(repositori),
      _sinkronkan = SinkronkanKeranjangBeranda(repositori);

  final PageController heroPage = PageController();
  final ValueNotifier<int> heroIndeks = ValueNotifier<int>(0);
  Timer? _heroTimer;
  Timer? _bufferTimer;
  Timer? _ulangTimer;
  int _percobaanBaru = 0;
  Timer? _animasiTimer;

  List<HeroBannerModel> banner = const [];
  List<Produk> baruTiba = const [];
  StatusBaruTiba statusBaru = StatusBaruTiba.memuat;
  String tentangKamiMd = _tentangKamiDefault;

  static const String _tentangKamiDefault = '''
# ME — Toko Online Pakaian & Aksesori

Aplikasi e-commerce fashion editorial minimalis (**Toko ME**) yang menghadirkan koleksi pakaian & aksesori kurasi studio dengan pengalaman belanja cepat, aman, dan transparan.

---

## Tim Developer

- **Melany Kresna P** — *Project Manager*: Mengoordinasikan perencanaan sprint, pembagian tugas tim, pemantauan progres pengerjaan, serta memastikan target rilis tercapai tepat waktu.
- **M Auril Aditya N** — *Mobile + Backend Developer*: Merancang Clean Architecture Flutter, membangun REST API & logika bisnis Laravel (checkout, ME Pay, chat, FCM, R2), serta integrasi end-to-end.
- **Syani Carissa** — *QA (Quality Assurance)*: Menyusun skenario pengujian fungsional & regresi serta mengawal stabilitas test suite otomatis.
- **Nada Hanunisa** — *API Developer*: Merancang, mendokumentasikan, dan memelihara kontrak endpoint REST API agar respons konsisten dan aman.
- **Fichri Aditya N** — *Database + Bug Hunter*: Mengelola perancangan skema basis data relasional, integritas transaksi, serta menelusuri dan menuntaskan bug lintas sistem.
- **Audina Ike Wati** — *Mobile Front End Developer*: Mengimplementasikan antarmuka pengguna Flutter bergaya editorial minimalis yang responsif dan konsisten.
- **Devia Amanda** — *System Analis*: Menganalisis kebutuhan bisnis, memetakan alur proses bisnis, dan menyusun spesifikasi teknis sistem.
''';

  /// Animasi masuk hanya sekali; tidak diulang saat kembali ke tab ini.
  bool animasiMasuk = true;

  bool _dibuang = false;

  ValueListenable<Set<int>> get favorit => repositori.favorit;

  /// Mulai mendengarkan sinyal penyegaran katalog dan jadwalkan akhir
  /// animasi masuk. Dipanggil sekali dari initState halaman.
  void mulai() {
    repositori.versiKatalog.addListener(_dariVersiKatalog);
    _animasiTimer = Timer(MotionDur.reveal * 2, () {
      if (!_dibuang) animasiMasuk = false;
    });
  }

  void _dariVersiKatalog() {
    muatSemua();
  }

  void _beritahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    repositori.versiKatalog.removeListener(_dariVersiKatalog);
    _heroTimer?.cancel();
    _bufferTimer?.cancel();
    _ulangTimer?.cancel();
    _animasiTimer?.cancel();
    heroPage.dispose();
    heroIndeks.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- data

  /// Indikator refresh dipaksa hilang setelah 3 detik; permintaan tetap
  /// berjalan di latar belakang dan memperbarui tampilan saat selesai.
  Future<void> muatSemua({bool paksa = false}) async {
    final muat = Future.wait([_ambilBanner(), muatBaruTiba(paksa: paksa)]);
    unawaited(_sinkronkan().catchError((_) {}));
    unawaited(_ambilTentangKami().catchError((_) {}));
    await muat.timeout(batasBuffer, onTimeout: () => const []);
  }

  Future<void> _ambilTentangKami() async {
    final md = await repositori.muatTentangKami();
    if (_dibuang || md == null || md.trim().isEmpty) return;
    if (md != tentangKamiMd) {
      tentangKamiMd = md;
      _beritahu();
    }
  }

  Future<void> _ambilBanner() async {
    if (banner.isEmpty && _muatBanner.tersimpan.isNotEmpty) {
      banner = List.of(_muatBanner.tersimpan);
      _beritahu();
    }
    final hasil = await _muatBanner();
    if (_dibuang) return;
    if (hasil != null && hasil.isNotEmpty) {
      banner = List.of(hasil);
      _beritahu();
    } else if (banner.isEmpty) {
      banner = AturanBeranda.bannerBawaan;
      _beritahu();
    }
    if (heroIndeks.value >= banner.length) heroIndeks.value = 0;
    aturTimerHero();
  }

  Future<void> muatBaruTiba({bool paksa = false}) async {
    final cache = _muatProdukBaru.tersimpan();
    if (cache != null) {
      baruTiba = cache;
      statusBaru = StatusBaruTiba.berhasil;
      _beritahu();
    } else if (baruTiba.isEmpty) {
      // Skeleton maksimal 3 detik, setelah itu dipaksa hilang.
      statusBaru = StatusBaruTiba.memuat;
      _beritahu();
      _bufferTimer?.cancel();
      _bufferTimer = Timer(batasBuffer, () {
        if (!_dibuang && statusBaru == StatusBaruTiba.memuat) {
          statusBaru = StatusBaruTiba.kosong;
          _beritahu();
        }
      });
    }
    final hasil = await _muatProdukBaru(paksa: paksa);
    _bufferTimer?.cancel();
    if (_dibuang) return;
    switch (hasil) {
      case Sukses(data: final daftar):
        baruTiba = daftar;
        statusBaru = baruTiba.isEmpty
            ? StatusBaruTiba.kosong
            : StatusBaruTiba.berhasil;
      case Gagal():
        if (baruTiba.isEmpty) statusBaru = StatusBaruTiba.galat;
    }
    _beritahu();
    _jadwalkanUlangBaruTiba();
  }

  /// Bila "Baru tiba" masih kosong/galat (server belum siap saat app dibuka),
  /// coba lagi otomatis beberapa kali agar muncul tanpa tarik-untuk-segarkan.
  void _jadwalkanUlangBaruTiba() {
    if (statusBaru == StatusBaruTiba.berhasil) {
      _percobaanBaru = 0;
      _ulangTimer?.cancel();
      return;
    }
    if (_dibuang || _percobaanBaru >= batasUlang) return;
    if (_ulangTimer?.isActive ?? false) return;
    _percobaanBaru++;
    _ulangTimer = Timer(jedaUlang * _percobaanBaru, () {
      if (!_dibuang && baruTiba.isEmpty) muatBaruTiba(paksa: true);
    });
  }

  // ---------------------------------------------------------------- hero

  void aturTimerHero() {
    _heroTimer?.cancel();
    if (_dibuang || banner.length <= 1) return;
    if (!ambientAktif()) return;
    _heroTimer = Timer(MotionDur.heroSlide, () async {
      if (_dibuang || !heroPage.hasClients) return;
      final berikut = (heroIndeks.value + 1) % banner.length;
      await heroPage.animateToPage(
        berikut,
        duration: MotionDur.reveal,
        curve: MotionCurve.glide,
      );
      aturTimerHero();
    });
  }

  /// Ambient berhenti saat aplikasi di latar belakang.
  void jedaHero() => _heroTimer?.cancel();

  void halamanHeroBerubah(int i) {
    heroIndeks.value = i;
    aturTimerHero();
  }

  // ---------------------------------------------------------------- aksi

  /// Balik favorit; true bila kini menjadi favorit.
  bool toggleFavorit(int produkId) => _toggleFavorit(produkId);

  Future<Hasil<void>> tambahKeTas({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) => _tambahKeTas(produkId: produkId, varianId: varianId, jumlah: jumlah);

  Future<void> sinkronkanKeranjang() => _sinkronkan();
}
