import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';
import '../../../core/hasil.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/page_transitions.dart';
import '../../../motion/pressable_scale.dart';
import '../../../motion/reveal_on_scroll.dart';
import '../../rincian_produk/presentation/halaman_rincian_produk.dart';
import '../../../services/state_katalog.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_shadows.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/modal_pilih_varian.dart';
import '../../../widgets/product_card.dart';
import '../../../widgets/soft_card.dart';
import '../../lookbook/presentation/halaman_lookbook.dart';
import '../data/beranda_repository_impl.dart';
import '../domain/beranda_repository.dart';
import 'beranda_controller.dart';
import 'halaman_tentang_kami.dart';
import 'me_prive_controller.dart';

/// Beranda ME sebagai landing page branding (design_mobile.md, hybrid
/// monokrom). Katalog lengkap ada di tab Jelajah; beranda bercerita tentang
/// brand dan mengarahkan ke sana.
///
/// Momen gerak khas layar ini:
/// - Reveal: header & hero masuk saat dibuka; setiap section berikutnya
///   masuk saat pertama kali terlihat ketika digulir.
/// - Transform: tombol "Daftar" ME Privé menyusut jadi lingkaran lalu centang.
/// - Celebrate: tombol hati pada kartu produk.
/// - Ambient (maks. 2): hero auto-slide + skala kartu di tengah rail.
class HalamanBeranda extends StatefulWidget {
  final void Function(int tabIndeks, String? storyAwal)? onPindahTab;

  /// Sumber data; bawaan memakai [StateKatalog] dari Provider.
  final BerandaRepository? repositori;

  const HalamanBeranda({super.key, this.onPindahTab, this.repositori});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda>
    with WidgetsBindingObserver {
  late final BerandaController _c;

  @override
  void initState() {
    super.initState();
    _c = BerandaController(
      repositori:
          widget.repositori ??
          BerandaRepositoryImpl(context.read<StateKatalog>()),
      ambientAktif: () => mounted && Motion.of(context).ambientAktif,
    );
    WidgetsBinding.instance.addObserver(this);
    _c.mulai();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.muatSemua();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ambient berhenti saat aplikasi di latar belakang (§8.11).
    if (state == AppLifecycleState.paused) {
      _c.jedaHero();
    } else if (state == AppLifecycleState.resumed) {
      _c.aturTimerHero();
    }
  }

  // ---------------------------------------------------------------- aksi

  void _bukaJelajah([String story = 'Semua']) {
    widget.onPindahTab?.call(1, story);
  }

  void _bukaLookbook() {
    Navigator.of(context).push(fadeThroughRoute(const HalamanLookbook()));
  }

  void _bukaDetail(Produk produk) {
    Navigator.of(context)
        .push(fadeThroughRoute(HalamanRincianProduk(produkId: produk.id)))
        .then((_) => _c.sinkronkanKeranjang());
  }

  void _toggleFavorit(Produk produk) {
    final kiniFavorit = _c.toggleFavorit(produk.id);
    final sebelumnya = !kiniFavorit;
    AppToast.tampilkan(
      context,
      pesan: sebelumnya ? 'Dihapus dari favorit' : 'Disimpan ke favorit',
      ikon: sebelumnya ? Icons.favorite_border_rounded : Icons.favorite_rounded,
      warnaIkon: sebelumnya ? AppColors.onSurfaceMuted : AppColors.danger,
    );
  }

  Future<void> _tambahKeTas(Produk produk) async {
    await ModalPilihVarian.tampilkanTambah(
      context,
      produk: produk,
      onKonfirmasi: (varian, jumlah) async {
        final hasil = await _c.tambahKeTas(
          produkId: produk.id,
          varianId: varian.id,
          jumlah: jumlah,
        );
        if (!mounted) return false;
        switch (hasil) {
          case Sukses():
            HapticFeedback.lightImpact();
            unawaited(_c.sinkronkanKeranjang());
            AppToast.tampilkan(
              context,
              pesan: hasil.denganCatatanTertunda(
                '${produk.nama} masuk ke tas.',
              ),
              ikon: Icons.shopping_bag_outlined,
            );
            return true;
          case Gagal(:final pesan):
            AppToast.tampilkan(
              context,
              pesan: pesan,
              ikon: Icons.error_outline_rounded,
              warnaIkon: AppColors.danger,
            );
            return false;
        }
      },
    );
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, _) => _bangun(context),
  );

  Widget _bangun(BuildContext context) {
    final masuk = _c.animasiMasuk;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.surface],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            onRefresh: () => _c.muatSemua(paksa: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              children: [
                // 1. Hero — paling atas, logo & tombol keranjang menyatu di dalam hero.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s12,
                    AppSpace.s8,
                    AppSpace.s12,
                    0,
                  ),
                  child: FadeSlideIn(
                    aktif: masuk,
                    delay: MotionDur.staggerJudul,
                    durasi: MotionDur.reveal,
                    dari: Offset.zero,
                    skalaAwal: 1.04,
                    child: _HeroCard(
                      banner: _c.banner,
                      page: _c.heroPage,
                      indeks: _c.heroIndeks,
                      animasiHeader: masuk,
                      onCta: _bukaJelajah,
                      onHalamanBerubah: _c.halamanHeroBerubah,
                    ),
                  ),
                ),

                // 2. Manifesto brand
                const _Manifesto(),

                // 3. Koleksi (kategori editorial)
                _SeksiKoleksi(onPilih: _bukaJelajah),

                // 4. Lookbook
                _Lookbook(onTap: _bukaLookbook),

                // 5. Sorotan baru tiba (cuplikan, katalog lengkap di Jelajah)
                RevealOnScroll(
                  child: _JudulSection(
                    label: 'Sorotan',
                    judul: 'Baru tiba di atelier',
                    aksi: 'Lihat katalog',
                    onAksi: _bukaJelajah,
                  ),
                ),
                _bangunRail(),

                // 6. Siluet baru (editorial split)
                _SiluetBaru(onTap: () => _bukaJelajah('Atasan & Kemeja')),

                // 7. Standar ME Studio
                const _NilaiBrand(),

                // 8. ME Privé
                const _MePrive(),

                // 9. Tentang Kami (paling bawah halaman Beranda)
                _TentangKami(
                  onBuka: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            HalamanTentangKami(markdown: _c.tentangKamiMd),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bangunRail() {
    const lebar = 164.0;
    const tinggi = lebar * 1.2 + 96;

    if (_c.statusBaru == StatusBaruTiba.memuat) {
      return SizedBox(
        height: tinggi,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s12),
          itemBuilder: (_, _) =>
              const SizedBox(width: lebar, child: _SkeletonKartu()),
        ),
      );
    }

    if (_c.statusBaru != StatusBaruTiba.berhasil) {
      final galat = _c.statusBaru == StatusBaruTiba.galat;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        child: _StateKosong(
          galat: galat,
          onAksi: galat
              ? () => _c.muatBaruTiba(paksa: true)
              : () => _bukaJelajah(),
          labelAksi: galat ? 'Coba lagi' : 'Buka katalog',
        ),
      );
    }

    return SizedBox(
      height: tinggi,
      child: _RailSkalaTengah(
        jumlah: _c.baruTiba.length,
        lebarItem: lebar,
        itemBuilder: (context, i) {
          final produk = _c.baruTiba[i];
          return RevealOnScroll(
            delay: MotionDur.staggerKartu * i,
            durasi: MotionDur.base,
            dari: const Offset(32, 0),
            skalaAwal: 0.96,
            child: ValueListenableBuilder<Set<int>>(
              valueListenable: _c.favorit,
              builder: (context, favorit, _) => ProductCard(
                produk: produk,
                favorit: favorit.contains(produk.id),
                onTap: () => _bukaDetail(produk),
                onFavorit: () => _toggleFavorit(produk),
                onTambah: () => _tambahKeTas(produk),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==================================================================== hero

class _HeroCard extends StatelessWidget {
  final List<HeroBannerModel> banner;
  final PageController page;
  final ValueNotifier<int> indeks;
  final bool animasiHeader;
  final VoidCallback onCta;
  final ValueChanged<int> onHalamanBerubah;

  const _HeroCard({
    required this.banner,
    required this.page,
    required this.indeks,
    required this.animasiHeader,
    required this.onCta,
    required this.onHalamanBerubah,
  });

  @override
  Widget build(BuildContext context) {
    final jumlah = banner.isEmpty ? 1 : banner.length;

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ClipRRect(
        borderRadius: AppRadius.panelAll,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: AppColors.surfaceMuted,
              child: PageView.builder(
                controller: page,
                itemCount: jumlah,
                onPageChanged: onHalamanBerubah,
                itemBuilder: (context, i) {
                  final b = banner.isEmpty ? null : banner[i];
                  final url = b != null && b.gambarUrl.isNotEmpty
                      ? b.gambarUrl
                      : FotoDummy.heroBanner;
                  return FotoDummy.bangunGambar(
                    url: url,
                    fit: BoxFit.cover,
                    cacheWidth: 1080,
                  );
                },
              ),
            ),
            const IgnorePointer(child: _Scrim()),
            // Header di dalam Hero: logo bulat kiri & tombol keranjang glass kanan.
            Positioned(
              top: AppSpace.s16,
              left: AppSpace.s16,
              right: AppSpace.s16,
              child: Row(
                children: [
                  Container(
                    width: AppSize.headerButton,
                    height: AppSize.headerButton,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/logo_notifikasi.png',
                      fit: BoxFit.cover,
                      semanticLabel: 'ME',
                    ),
                  ),
                  const Spacer(),
                  FadeSlideIn(
                    aktif: animasiHeader,
                    dari: const Offset(0, -12),
                    child: const AvatarHeaderUser(size: AppSize.headerButton),
                  ),
                ],
              ),
            ),
            Positioned(
              left: AppSpace.s20,
              right: AppSpace.s20,
              bottom: AppSpace.s20,
              child: ValueListenableBuilder<int>(
                valueListenable: indeks,
                builder: (context, i, _) {
                  final b = banner.isEmpty
                      ? null
                      : banner[i.clamp(0, banner.length - 1)];
                  return _TeksHero(
                    // Teks berganti dengan fade + naik saat slide berubah.
                    key: ValueKey<int>(b?.id ?? 0),
                    judul: b?.judul ?? 'ME Minimalism',
                    subjudul: b?.subjudul ?? '',
                    jumlah: jumlah,
                    indeks: i,
                    onCta: onCta,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Overlay gelap foto editorial: transparan (atas) → 0.45 (bawah).
class _Scrim extends StatelessWidget {
  const _Scrim();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.35, 1],
          colors: [AppColors.scrimTop, AppColors.scrimBottom],
        ),
      ),
    );
  }
}

class _TeksHero extends StatelessWidget {
  final String judul;
  final String subjudul;
  final int jumlah;
  final int indeks;
  final VoidCallback onCta;

  const _TeksHero({
    super.key,
    required this.judul,
    required this.subjudul,
    required this.jumlah,
    required this.indeks,
    required this.onCta,
  });

  @override
  Widget build(BuildContext context) {
    final durasi = Motion.of(context).scaled(MotionDur.quick);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeSlideIn(
          dari: const Offset(0, 12),
          delay: MotionDur.staggerChip,
          child: Text(
            judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.display.copyWith(color: AppColors.onPhoto),
          ),
        ),
        if (subjudul.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s8),
          FadeSlideIn(
            dari: const Offset(0, 12),
            delay: MotionDur.staggerChip * 2,
            child: Text(
              subjudul,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body.copyWith(color: AppColors.onPhotoMuted),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        Row(
          children: [
            _TombolTerang(label: 'Jelajahi koleksi', onTap: onCta),
            const Spacer(),
            if (jumlah > 1)
              Row(
                children: [
                  for (var d = 0; d < jumlah; d++)
                    AnimatedContainer(
                      duration: durasi,
                      curve: MotionCurve.morph,
                      margin: const EdgeInsets.only(left: AppSpace.s4),
                      width: d == indeks ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: d == indeks
                            ? AppColors.onPhoto
                            : AppColors.glassBorder,
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Tombol pill putih di atas foto (bukan tombol hitam — hanya satu per layar).
class _TombolTerang extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TombolTerang({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      jenis: JenisTekan.cta,
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: AppSize.headerButton,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppText.button),
            const SizedBox(width: AppSpace.s8),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: AppColors.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _PillGlass extends StatelessWidget {
  final String teks;

  const _PillGlass({required this.teks});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s4 + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Text(
        teks,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.label.copyWith(color: AppColors.onPhoto),
      ),
    );
  }
}

// ==================================================================== brand

class _LabelSeksi extends StatelessWidget {
  final String teks;

  const _LabelSeksi(this.teks);

  @override
  Widget build(BuildContext context) {
    return Text(
      teks.toUpperCase(),
      style: AppText.label.copyWith(letterSpacing: 1.6),
    );
  }
}

class _Manifesto extends StatelessWidget {
  const _Manifesto();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s40,
        AppSpace.layar,
        AppSpace.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RevealOnScroll(
            dari: Offset(0, 16),
            child: _LabelSeksi('Manifesto desain'),
          ),
          const SizedBox(height: AppSpace.s12),
          const RevealOnScroll(
            delay: MotionDur.staggerJudul,
            child: Text(
              '“Kesederhanaan adalah wujud kemewahan tertinggi.”',
              style: AppText.h1,
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          RevealOnScroll(
            delay: MotionDur.staggerJudul * 2,
            child: Text(
              'Setiap potong ME dirancang di atelier kami dengan material '
              'pilihan dan jahitan yang dibuat untuk bertahan lintas musim — '
              'bukan sekadar mengikuti tren.',
              style: AppText.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _JudulSection extends StatelessWidget {
  final String? label;
  final String judul;
  final String? aksi;
  final VoidCallback? onAksi;

  const _JudulSection({
    this.label,
    required this.judul,
    this.aksi,
    this.onAksi,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s40,
        AppSpace.layar,
        AppSpace.s16,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[
                  _LabelSeksi(label!),
                  const SizedBox(height: AppSpace.s8),
                ],
                Text(judul, style: AppText.h2),
              ],
            ),
          ),
          if (aksi != null)
            PressableScale(
              jenis: JenisTekan.chip,
              onTap: onAksi,
              semanticLabel: aksi,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      aksi!,
                      style: AppText.caption.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: AppColors.onSurface,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SeksiKoleksi extends StatelessWidget {
  final ValueChanged<String> onPilih;

  const _SeksiKoleksi({required this.onPilih});

  @override
  Widget build(BuildContext context) {
    // story = label yang dipahami tab Jelajah (lihat halaman_katalog.dart).
    final koleksi = [
      ('01', 'Atasan & Kemeja', FotoDummy.katAtasan, 'Atasan & Kemeja'),
      ('02', 'Bawahan & Celana', FotoDummy.katBawahan, 'Bawahan & Celana'),
      ('03', 'Outerwear & Jas', FotoDummy.katOuterwear, 'Outerwear & Jas'),
      ('04', 'Kulit & Tas', FotoDummy.katAksesori, 'Kulit & Tas'),
    ];
    const lebar = 200.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RevealOnScroll(
          child: _JudulSection(
            label: 'Koleksi',
            judul: 'Dikurasi untuk musim ini',
          ),
        ),
        SizedBox(
          height: lebar * 4 / 3,
          child: _RailSkalaTengah(
            jumlah: koleksi.length,
            lebarItem: lebar,
            itemBuilder: (context, i) {
              final (kode, judul, foto, story) = koleksi[i];
              return RevealOnScroll(
                delay: MotionDur.staggerKartu * i,
                durasi: MotionDur.base,
                dari: const Offset(32, 0),
                skalaAwal: 0.96,
                child: PressableScale(
                  jenis: JenisTekan.kartu,
                  onTap: () => onPilih(story),
                  semanticLabel: 'Koleksi $judul',
                  child: ClipRRect(
                    borderRadius: AppRadius.cardAll,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: AppColors.surfaceMuted,
                          child: FotoDummy.bangunGambar(
                            url: foto,
                            fit: BoxFit.cover,
                            cacheWidth: 600,
                          ),
                        ),
                        const _Scrim(),
                        Positioned(
                          left: AppSpace.s16,
                          right: AppSpace.s16,
                          bottom: AppSpace.s16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kode,
                                style: AppText.label.copyWith(
                                  color: AppColors.onPhotoMuted,
                                ),
                              ),
                              const SizedBox(height: AppSpace.s4),
                              Text(
                                judul,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.h2.copyWith(
                                  color: AppColors.onPhoto,
                                  fontSize: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Lookbook extends StatelessWidget {
  final VoidCallback onTap;

  const _Lookbook({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s40,
        AppSpace.layar,
        0,
      ),
      child: RevealOnScroll(
        dari: Offset.zero,
        skalaAwal: 1.04,
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: ClipRRect(
            borderRadius: AppRadius.panelAll,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.surfaceMuted,
                  child: FotoDummy.bangunGambar(
                    url: FotoDummy.manifesto,
                    fit: BoxFit.cover,
                    cacheWidth: 1080,
                  ),
                ),
                const _Scrim(),
                Positioned(
                  left: AppSpace.s20,
                  right: AppSpace.s20,
                  bottom: AppSpace.s20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _PillGlass(teks: 'Edisi kolektor'),
                      const SizedBox(height: AppSpace.s12),
                      Text(
                        'The Monochrome Capsule',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.h1.copyWith(color: AppColors.onPhoto),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        'Vol. 04 — Autumn / Winter',
                        style: AppText.body.copyWith(
                          color: AppColors.onPhotoMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _TombolTerang(label: 'Lihat lookbook', onTap: onTap),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SiluetBaru extends StatelessWidget {
  final VoidCallback onTap;

  const _SiluetBaru({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s40,
        AppSpace.layar,
        0,
      ),
      child: RevealOnScroll(
        child: PressableScale(
          jenis: JenisTekan.kartu,
          onTap: onTap,
          semanticLabel: 'Siluet baru',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 11,
                child: ClipRRect(
                  borderRadius: AppRadius.cardAll,
                  child: ColoredBox(
                    color: AppColors.surfaceMuted,
                    child: FotoDummy.bangunGambar(
                      url: FotoDummy.siluetBaru,
                      fit: BoxFit.cover,
                      cacheWidth: 1080,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s16),
              const _LabelSeksi('Siluet baru'),
              const SizedBox(height: AppSpace.s8),
              const Text('Garis arsitektural', style: AppText.h2),
              const SizedBox(height: AppSpace.s8),
              Text(
                'Potongan tegas yang merayakan proporsi tubuh kontemporer.',
                style: AppText.body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NilaiBrand extends StatelessWidget {
  const _NilaiBrand();

  @override
  Widget build(BuildContext context) {
    const nilai = [
      (
        Icons.verified_outlined,
        '100% autentik',
        'Dikurasi dengan standar material atelier.',
      ),
      (
        Icons.sync_alt_rounded,
        'Pengembalian 14 hari',
        'Tukar ukuran atau ajukan retur langsung dari aplikasi.',
      ),
      (
        Icons.local_shipping_outlined,
        'Pengiriman terlacak',
        'Pantau perjalanan pesananmu sampai di depan pintu.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RevealOnScroll(
          child: _JudulSection(
            label: 'Standar ME Studio',
            judul: 'Dibuat dengan sungguh-sungguh',
          ),
        ),
        for (var i = 0; i < nilai.length; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.layar,
              0,
              AppSpace.layar,
              AppSpace.s12,
            ),
            child: RevealOnScroll(
              delay: MotionDur.staggerKartu * i,
              dari: const Offset(0, 20),
              child: Container(
                padding: const EdgeInsets.all(AppSpace.s16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSize.headerButton,
                      height: AppSize.headerButton,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        nilai[i].$1,
                        size: 20,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nilai[i].$2, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(nilai[i].$3, style: AppText.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================================================================== privé

class _MePrive extends StatefulWidget {
  const _MePrive();

  @override
  State<_MePrive> createState() => _MePriveState();
}

class _MePriveState extends State<_MePrive> {
  final TextEditingController _email = TextEditingController();
  final MePriveController _c = MePriveController();

  @override
  void dispose() {
    _c.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _daftar() {
    return _c.daftar(
      _email.text,
      jedaCelebrate: Motion.of(context).scaled(MotionDur.celebrate),
      emailTidakValid: () => AppToast.tampilkan(
        context,
        pesan: 'Masukkan alamat email yang valid',
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
      ),
      mulaiProses: () => FocusScope.of(context).unfocus(),
      setelahBerhasil: () {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        _email.clear();
        AppToast.tampilkan(
          context,
          pesan: 'Terima kasih telah bergabung di ME Privé',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, _) => _bangun(context),
  );

  Widget _bangun(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s40,
        AppSpace.layar,
        0,
      ),
      child: RevealOnScroll(
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.panelAll,
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _LabelSeksi('ME Privé'),
              const SizedBox(height: AppSpace.s8),
              const Text('Akses pratinjau eksklusif', style: AppText.h2),
              const SizedBox(height: AppSpace.s8),
              Text(
                'Jadilah yang pertama melihat rilis terbatas dan lookbook '
                'privat setiap musim.',
                style: AppText.body,
              ),
              const SizedBox(height: AppSpace.s20),
              Container(
                height: AppSize.searchBar,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.pillAll,
                ),
                alignment: Alignment.centerLeft,
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _daftar(),
                  style: AppText.body.copyWith(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Alamat email kamu',
                    hintStyle: AppText.body,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _TombolMorph(
                memuat: _c.memuat,
                berhasil: _c.berhasil,
                label: 'Daftar',
                onTap: _daftar,
              ),
              const SizedBox(height: AppSpace.s12),
              Center(
                child: Text(
                  'Privasimu terjaga. Berhenti berlangganan kapan saja.',
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu-satunya tombol hitam penuh di Beranda. Transform §8.5 no. 1:
/// lebar penuh → lingkaran 58×58 berisi spinner → centang (pop) → melebar.
class _TombolMorph extends StatelessWidget {
  final bool memuat;
  final bool berhasil;
  final String label;
  final VoidCallback onTap;

  const _TombolMorph({
    required this.memuat,
    required this.berhasil,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final menyusut = memuat || berhasil;

    return LayoutBuilder(
      builder: (context, c) {
        return Center(
          child: PressableScale(
            jenis: JenisTekan.cta,
            onTap: onTap,
            semanticLabel: label,
            child: AnimatedContainer(
              duration: motion.scaled(MotionDur.base),
              curve: MotionCurve.morph,
              width: menyusut ? AppSize.cta : c.maxWidth,
              height: AppSize.cta,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: AppRadius.pillAll,
                boxShadow: menyusut ? AppShadows.soft : AppShadows.lift,
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: motion.scaled(MotionDur.quick),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: CurvedAnimation(parent: anim, curve: MotionCurve.pop),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: memuat
                    ? const SizedBox(
                        key: ValueKey('memuat'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : berhasil
                    ? const Icon(
                        Icons.check_rounded,
                        key: ValueKey('berhasil'),
                        color: AppColors.onPrimary,
                      )
                    : Text(
                        label,
                        key: const ValueKey('label'),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: AppText.button.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
// ==================================================================== util

/// List horizontal yang membesarkan kartu di tengah viewport
/// (scale 1.0 di tengah → 0.94 di tepi, design_mobile.md §8.8).
class _RailSkalaTengah extends StatefulWidget {
  final int jumlah;
  final double lebarItem;
  final IndexedWidgetBuilder itemBuilder;

  const _RailSkalaTengah({
    required this.jumlah,
    required this.lebarItem,
    required this.itemBuilder,
  });

  @override
  State<_RailSkalaTengah> createState() => _RailSkalaTengahState();
}

class _RailSkalaTengahState extends State<_RailSkalaTengah> {
  final ScrollController _c = ScrollController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aktif = Motion.of(context).ambientAktif;
    const jarak = AppSpace.s12;

    return LayoutBuilder(
      builder: (context, constraints) {
        final lebarLayar = constraints.maxWidth;
        return ListView.separated(
          controller: _c,
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          itemCount: widget.jumlah,
          separatorBuilder: (_, _) => const SizedBox(width: jarak),
          itemBuilder: (context, i) {
            final anak = SizedBox(
              width: widget.lebarItem,
              child: widget.itemBuilder(context, i),
            );
            if (!aktif) return anak;
            return AnimatedBuilder(
              animation: _c,
              child: anak,
              builder: (context, child) {
                final posisi = _c.hasClients ? _c.offset : 0.0;
                final tengahItem =
                    AppSpace.layar +
                    i * (widget.lebarItem + jarak) +
                    widget.lebarItem / 2 -
                    posisi;
                final jarakTengah =
                    ((tengahItem - lebarLayar / 2).abs() / (lebarLayar / 2))
                        .clamp(0.0, 1.0);
                return Transform.scale(
                  scale: 1 - 0.06 * jarakTengah,
                  child: child,
                );
              },
            );
          },
        );
      },
    );
  }
}

class _SkeletonKartu extends StatelessWidget {
  const _SkeletonKartu();

  @override
  Widget build(BuildContext context) {
    return AppSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1 / 1.2,
            child: AppSkeleton.kotak(radius: AppRadius.cardAll),
          ),
          const SizedBox(height: AppSpace.s12),
          AppSkeleton.kotak(width: 110, height: 14, radius: AppRadius.pillAll),
          const SizedBox(height: AppSpace.s8),
          AppSkeleton.kotak(width: 70, height: 12, radius: AppRadius.pillAll),
          const SizedBox(height: AppSpace.s8),
          AppSkeleton.kotak(width: 90, height: 14, radius: AppRadius.pillAll),
        ],
      ),
    );
  }
}

class _StateKosong extends StatelessWidget {
  final bool galat;
  final VoidCallback onAksi;
  final String labelAksi;

  const _StateKosong({
    required this.galat,
    required this.onAksi,
    required this.labelAksi,
  });

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s24),
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.8, end: 1),
              duration: Motion.of(context).scaled(MotionDur.celebrate),
              curve: MotionCurve.pop,
              builder: (context, s, child) =>
                  Transform.scale(scale: s, child: child),
              child: Icon(
                galat ? Icons.cloud_off_rounded : Icons.checkroom_outlined,
                size: 64,
                color: AppColors.surfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Text(
              galat ? 'Gagal memuat produk' : 'Belum ada produk',
              style: AppText.title,
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              galat
                  ? 'Periksa koneksi lalu coba lagi.'
                  : 'Lihat koleksi lengkap di katalog.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
            const SizedBox(height: AppSpace.s16),
            PressableScale(
              jenis: JenisTekan.cta,
              onTap: onAksi,
              child: Container(
                height: AppSize.chip + 4,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(labelAksi, style: AppText.button),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TentangKami extends StatelessWidget {
  final VoidCallback onBuka;

  const _TentangKami({required this.onBuka});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        0,
        AppSpace.layar,
        AppSpace.s32,
      ),
      child: SoftCard(
        padding: const EdgeInsets.all(AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _LabelSeksi('STUDIO // ME'),
            const SizedBox(height: AppSpace.s4),
            Text('Tentang Kami', style: AppText.h2),
            const SizedBox(height: AppSpace.s8),
            Text(
              'Kenali visi editorial ME Atelier, fitur platform, serta tim di balik pengembangan aplikasi.',
              style: AppText.body.copyWith(color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpace.s16),
            PressableScale(
              jenis: JenisTekan.cta,
              onTap: onBuka,
              child: Container(
                height: AppSize.chip + 6,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Baca selengkapnya',
                      style: AppText.button.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppColors.onPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
