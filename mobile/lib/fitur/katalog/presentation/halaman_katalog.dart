import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/hasil.dart';
import '../../../services/state_katalog.dart';
import '../../../services/state_pengguna.dart';
import '../../../models/produk.dart';
import '../../../theme.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/modal_pilih_varian.dart';
import '../../../widgets/notifikasi_geser.dart';
import '../../keranjang/data/keranjang_repository_impl.dart';
import '../../keranjang/domain/usecases/tambah_ke_keranjang.dart';
import '../../keranjang/presentation/halaman_keranjang.dart';
import '../../rincian_produk/presentation/halaman_rincian_produk.dart';
import '../data/katalog_repository_impl.dart';
import '../domain/katalog_repository.dart';
import '../domain/usecases/muat_hero_banner.dart';
import '../domain/usecases/muat_jumlah_item_keranjang.dart';
import '../domain/usecases/muat_produk_katalog.dart';
import 'aksi_produk_katalog.dart';
import 'katalog_controller.dart';
import 'konten_beranda.dart';
import 'konten_jelajah.dart';
import 'story_highlights.dart';
import 'widget_pendukung_katalog.dart';

class HalamanKatalog extends StatefulWidget {
  final bool modeJelajah;
  final String? storyAwal;
  final void Function(int tabIndeks, String? storyAwal)? onPindahTab;

  /// Sumber data katalog; bila null memakai implementasi nyata di atas
  /// [StateKatalog] dari Provider (tes memakai fake).
  final KatalogRepository? repositori;

  /// Use case tambah ke tas; bawaan memakai repositori keranjang nyata.
  final TambahKeKeranjang? tambahKeKeranjang;

  const HalamanKatalog({
    super.key,
    this.modeJelajah = false,
    this.storyAwal,
    this.onPindahTab,
    this.repositori,
    this.tambahKeKeranjang,
  });

  @override
  State<HalamanKatalog> createState() => _HalamanKatalogState();
}

class _HalamanKatalogState extends State<HalamanKatalog>
    with WidgetsBindingObserver {
  late final KatalogController _c;
  late final TambahKeKeranjang _tambahKeKeranjang;
  late final AksiProdukKatalog _aksi;

  @override
  void initState() {
    super.initState();
    final repo =
        widget.repositori ??
        KatalogRepositoryImpl(context.read<StateKatalog>());
    _tambahKeKeranjang =
        widget.tambahKeKeranjang ??
        const TambahKeKeranjang(KeranjangRepositoryImpl());
    _c = KatalogController(
      modeJelajah: widget.modeJelajah,
      storyAwal: widget.storyAwal,
      muatProduk: MuatProdukKatalog(repo),
      muatHeroBanner: MuatHeroBanner(repo),
      muatJumlahKeranjang: MuatJumlahItemKeranjang(repo),
      onJumlahKeranjang: StatePengguna.perbaruiJumlahKeranjang,
    );
    _aksi = AksiProdukKatalog(
      toggleWishlist: _toggleWishlist,
      tambahKeranjang: _tambahItemKeKeranjang,
      bukaRincian: _bukaRincian,
    );

    WidgetsBinding.instance.addObserver(this);
    StatePengguna.versiKatalogNotifier.addListener(_saatVersiKatalog);
    _c.muatData();
  }

  void _saatVersiKatalog() => _c.muatData();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _c.saatAplikasiDilanjutkan();
    }
  }

  @override
  void didUpdateWidget(covariant HalamanKatalog oldWidget) {
    super.didUpdateWidget(oldWidget);
    _c.saatStoryAwalBerubah(widget.storyAwal);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    StatePengguna.versiKatalogNotifier.removeListener(_saatVersiKatalog);
    _c.dispose();
    super.dispose();
  }

  void _toggleWishlist(Produk produk) {
    final ditambah = _c.toggleWishlist(produk.id);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (!ditambah) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${produk.nama} dihapus dari Wishlist'),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.favorite, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('${produk.nama} ditambahkan ke Wishlist')),
            ],
          ),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _bukaRincian(Produk produk) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HalamanRincianProduk(produkId: produk.id),
      ),
    ).then((_) => _c.muatData());
  }

  Future<void> _tambahItemKeKeranjang(Produk produk) async {
    // Tampilkan overlay pemilihan ukuran, warna, dan kuantitas sebelum masuk ke keranjang
    await ModalPilihVarian.tampilkanTambah(
      context,
      produk: produk,
      onKonfirmasi: (varian, jumlah) async {
        final hasil = await _tambahKeKeranjang(
          produkId: produk.id,
          varianId: varian.id,
          jumlah: jumlah,
        );

        if (!mounted) return false;

        switch (hasil) {
          case final Sukses<void> sukses:
            // Cukup perbarui badge tas; daftar produk tidak dimuat ulang.
            unawaited(_c.muatBadgeKeranjang().catchError((_) {}));
            NotifikasiGeser.tampilkan(
              context,
              pesan: sukses.denganCatatanTertunda(
                '${produk.nama} (${varian.ukuran}, ${varian.warna}) x$jumlah berhasil ditambahkan ke Tas Belanja.',
              ),
              durasi: const Duration(milliseconds: 2200),
              labelAksi: 'LIHAT',
              onAksi: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HalamanKeranjang(),
                  ),
                ).then((_) => _c.muatData());
              },
            );
            return true;
          case Gagal(:final pesan):
            NotifikasiGeser.tampilkan(
              context,
              pesan: pesan,
              warnaLatar: TemaAplikasi.errorColor,
              durasi: const Duration(milliseconds: 2200),
            );
            return false;
        }
      },
    );
  }

  void _daftarVipNewsletter() {
    final email = _c.emailVipController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan alamat email yang valid.'),
          backgroundColor: TemaAplikasi.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _c.emailVipController.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Terima kasih telah bergabung dengan ME Privé.'),
        backgroundColor: TemaAplikasi.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: TemaAplikasi.surfaceBright,
          appBar: (widget.modeJelajah || _c.tampilkanPencarian)
              ? _bangunHeader()
              : null,
          body: RefreshIndicator(
            color: TemaAplikasi.primary,
            onRefresh: () => _c.muatData(paksa: true),
            child: SingleChildScrollView(
              controller: _c.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Di Halaman Jelajah: ADA Story Circle (tanpa 'Baru Tiba')
                  // Di Halaman Beranda: TIDAK ADA Story Circle
                  if (widget.modeJelajah) StoryHighlights(c: _c),

                  // Konten Halaman
                  if (widget.modeJelajah)
                    KontenJelajah(c: _c, aksi: _aksi)
                  else
                    KontenBeranda(
                      c: _c,
                      onPindahTab: widget.onPindahTab,
                      aksi: _aksi,
                      onDaftarVip: _daftarVipNewsletter,
                    ),
                ],
              ),
            ),
          ),
          floatingActionButton:
              (!widget.modeJelajah && _c.tampilkanTombolKeAtas)
              ? FloatingActionButton.small(
                  backgroundColor: TemaAplikasi.primary,
                  foregroundColor: TemaAplikasi.onPrimary,
                  elevation: 4,
                  shape: const CircleBorder(),
                  onPressed: () {
                    _c.scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  tooltip: 'Kembali ke Atas',
                  child: const Icon(Icons.keyboard_arrow_up_rounded, size: 22),
                )
              : null,
        );
      },
    );
  }

  PreferredSizeWidget _bangunHeader() {
    if (_c.tampilkanPencarian) {
      return AppBar(
        backgroundColor: TemaAplikasi.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: TextField(
          controller: _c.cariController,
          autofocus: true,
          style: const TextStyle(
            fontFamily: TemaAplikasi.fontTeks,
            fontSize: 14,
            color: TemaAplikasi.primary,
          ),
          decoration: const InputDecoration(
            hintText: 'Cari kemeja, celana, tas, aksesori...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintStyle: TextStyle(
              fontFamily: TemaAplikasi.fontTeks,
              color: TemaAplikasi.mutedGray,
              fontSize: 13,
            ),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _c.muatProduk(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, size: 22),
            onPressed: () {
              _c.tutupPencarian();
            },
          ),
        ],
      );
    }

    // Header sesuai design_mobile.md: logo.png di kiri + search pill + aksi kanan
    return AppBar(
      backgroundColor: const Color(0xFFFAFAFA),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 26,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F3),
                borderRadius: BorderRadius.circular(999),
              ),
              child: InkWell(
                onTap: () {
                  _c.bukaPencarian();
                },
                borderRadius: BorderRadius.circular(999),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: Color(0xFF8B8C8E),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cari koleksi ME...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: TemaAplikasi.fontTeks,
                            fontSize: 13,
                            color: Color(0xFF8B8C8E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        const TombolNotifikasiHeader(),
        const TombolTasHeader(tanpaLatarLingkaran: true),
      ],
      bottom: (!_c.modeJelajah)
          ? HeaderScrollProgress(controller: _c.scrollController)
          : null,
    );
  }
}
