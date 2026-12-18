import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../../services/state_pengguna.dart';
import '../../../theme.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/latar_video.dart';
import 'katalog_controller.dart';

/// Hero banner penuh lebar di Beranda: parallax, slider, tombol tas, pencarian.
class HeroBannerBeranda extends StatelessWidget {
  static const String asetVideo = 'assets/videos/video1.mp4';

  final KatalogController c;
  final double posisiScroll;
  const HeroBannerBeranda({
    super.key,
    required this.c,
    required this.posisiScroll,
  });

  @override
  Widget build(BuildContext context) {
    final parallaxOffset = (posisiScroll * 0.35).clamp(0.0, 100.0);
    final overscrollScale = posisiScroll < 0
        ? (-posisiScroll / 350.0).clamp(0.0, 0.25)
        : 0.0;
    final textOpacity = (1.0 - (posisiScroll / 300.0)).clamp(0.0, 1.0);

    final jumlahBanner = c.daftarHeroBanner.isNotEmpty
        ? c.daftarHeroBanner.length
        : 1;
    final indeksAman = c.heroBannerIndeks.clamp(0, jumlahBanner - 1);
    final bannerAktif = c.daftarHeroBanner.isNotEmpty
        ? c.daftarHeroBanner[indeksAman]
        : null;

    final judulText = bannerAktif?.judul.isNotEmpty == true
        ? bannerAktif!.judul
        : 'ME MINIMALISM';
    final subjudulText = bannerAktif?.subjudul.isNotEmpty == true
        ? bannerAktif!.subjudul
        : 'Eksplorasi siluet bersih, material linen premium, dan palet monokrom abadi.';

    final urlFotoCadangan =
        bannerAktif != null && bannerAktif.gambarUrl.isNotEmpty
        ? bannerAktif.gambarUrl
        : FotoDummy.heroBanner;

    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        height: 450,
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        decoration: BoxDecoration(
          color: TemaAplikasi.primary,
          borderRadius: BorderRadius.circular(28),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video fashion sebagai latar hero (parallax); foto banner dari
            // admin hanya tampil bila video belum siap atau tidak didukung.
            Transform.translate(
              offset: Offset(0, -parallaxOffset * 0.4),
              child: Transform.scale(
                scale: 1.08 + overscrollScale,
                child: LatarVideo(
                  aset: asetVideo,
                  cadangan: FotoDummy.bangunGambar(
                    url: urlFotoCadangan,
                    fit: BoxFit.cover,
                    cacheWidth: 1080,
                  ),
                ),
              ),
            ),

            // Penggeser banner tak terlihat: tetap menggerakkan judul, subjudul,
            // dan penunjuk halaman (geser manual maupun otomatis).
            PageView.builder(
              controller: c.heroBannerPageController,
              itemCount: jumlahBanner,
              onPageChanged: (index) {
                c.setHeroBannerIndeks(index);
              },
              itemBuilder: (context, index) => const SizedBox.expand(),
            ),

            // Gradient Overlay Dramatis + scrim tipis di atas untuk header hero
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Colors.transparent,
                    Color(0x4D000000),
                    Color(0xEE000000),
                  ],
                  stops: [0.0, 0.24, 0.55, 1.0],
                ),
              ),
            ),

            // Header di dalam Hero (logo.png bulat kiri + tombol keranjang glass kanan)
            Positioned(
              top: 14,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: StatePengguna.jumlahKeranjangNotifier,
                    builder: (context, totalItem, _) => CircleIconButton.glass(
                      ikon: Icons.shopping_bag_outlined,
                      tooltip: 'Tas Belanja',
                      onTap: () => NavigasiUniversal.keKeranjang(context),
                      badge: totalItem > 0
                          ? LencanaHeader(jumlah: totalItem)
                          : null,
                    ),
                  ),
                ],
              ),
            ),

            // Teks Hero & Search Bar Glass di Bagian Bawah
            Opacity(
              opacity: textOpacity,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      judulText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: TemaAplikasi.fontJudul,
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subjudulText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                    if (jumlahBanner > 1) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: List.generate(jumlahBanner, (i) {
                          final aktif = i == indeksAman;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(right: 6),
                            width: aktif ? 22 : 6,
                            height: 3,
                            decoration: BoxDecoration(
                              color: aktif
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          );
                        }),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Search Bar Frosted Glass di dalam Hero
                    GestureDetector(
                      onTap: () {
                        c.bukaPencarian();
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            height: 54,
                            padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.30),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.search_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Search...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: SweepGradient(
                                      colors: [
                                        Color(0xFFAFC8F0),
                                        Color(0xFFF7C9D0),
                                        Color(0xFFFFFFFF),
                                        Color(0xFF8FB6E8),
                                        Color(0xFFD9C7F0),
                                        Color(0xFFAFC8F0),
                                      ],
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
