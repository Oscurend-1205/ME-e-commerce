import 'package:material_ui/material_ui.dart';

import '../../../enums.dart';
import '../../../theme.dart';
import 'aksi_produk_katalog.dart';
import 'katalog_controller.dart';
import 'daftar_produk_koleksi.dart';
import 'hero_banner_beranda.dart';
import 'kategori_pilihan.dart';
import 'seksi_editorial_beranda.dart';
import 'widget_pendukung_katalog.dart';

/// Konten landing Beranda: hero, marquee, koleksi baru tiba, kategori, editorial.
class KontenBeranda extends StatelessWidget {
  final KatalogController c;
  final void Function(int tabIndeks, String? storyAwal)? onPindahTab;
  final AksiProdukKatalog aksi;
  final VoidCallback onDaftarVip;
  const KontenBeranda({
    super.key,
    required this.c,
    required this.onPindahTab,
    required this.aksi,
    required this.onDaftarVip,
  });

  @override
  Widget build(BuildContext context) {
    final produkBaruTiba = c.produkBaruTiba;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Hero Banner dengan Efek Animasi Scroll Parallax & Overscroll Scale
        ValueListenableBuilder<double>(
          valueListenable: c.scrollOffset,
          builder: (context, offset, _) =>
              HeroBannerBeranda(c: c, posisiScroll: offset),
        ),

        // 2. Animated Continuous Marquee Ribbon
        const MarqueeRunningText(
          text:
              '✦ BARU TIBA DI ATELIER • EDISI TERBATAS 2026 • READY-TO-WEAR & HAUTE COUTURE • GRATIS PENGIRIMAN EKSPRES • PERSONAL STYLIST CONCIERGE ✦',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 2.0,
            fontWeight: FontWeight.w600,
            color: Color(0xFFE5E2E1),
          ),
          height: 34,
        ),

        // 3. Section Koleksi Baru Tiba
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'ÉDITION LIMITÉE // MUSIM INI',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w600,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Koleksi Baru Tiba',
                        style: TextStyle(
                          fontFamily: TemaAplikasi.fontJudul,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                    ],
                  ),
                  if (c.keadaan == KeadaanMuat.berhasil)
                    Text(
                      '${produkBaruTiba.length} ARTIKEL',
                      style: const TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.mutedGray,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Potongan esensial modern dan siluet minimalis terkini yang baru saja mendarat di studio.',
                style: TextStyle(
                  fontSize: 12,
                  color: TemaAplikasi.secondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),

        // 4. Grid Produk Koleksi Baru Tiba
        DaftarProdukKoleksi(c: c, items: produkBaruTiba, aksi: aksi),

        const SizedBox(height: 14),

        // Tombol Jelajahi Semua Produk untuk Navigasi ke Tab Jelajah
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                onPindahTab?.call(1, 'Semua');
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: TemaAplikasi.primary, width: 1),
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(vertical: 13),
                backgroundColor: Colors.transparent,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    'JELAJAHI SEMUA PRODUK',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: TemaAplikasi.primary,
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),

        // 5. Kategori Pilihan (Curated Categories 2x2 Grid)
        KategoriPilihan(c: c, onPindahTab: onPindahTab),

        // 6. Manifesto Editorial Inset / Campaign Showcase
        ManifestoEditorial(c: c),

        // 7. Curated Editorial Highlight (Asymmetric Banner)
        CuratedEditorialHighlight(c: c),

        // 8. Pelayanan & Garansi Eksklusif (Trust Badges)
        const PelayananEksklusif(),

        // 9. Newsletter / VIP Club Editorial Sign-up
        NewsletterVip(c: c, onDaftar: onDaftarVip),

        const SizedBox(height: 28),
      ],
    );
  }
}
