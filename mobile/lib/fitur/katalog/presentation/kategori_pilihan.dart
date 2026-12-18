import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../../../widgets/foto_dummy.dart';
import 'katalog_controller.dart';

/// Kategori Pilihan (grid 2x2 foto editorial) di Beranda.
class KategoriPilihan extends StatelessWidget {
  final KatalogController c;
  final void Function(int tabIndeks, String? storyAwal)? onPindahTab;
  const KategoriPilihan({
    super.key,
    required this.c,
    required this.onPindahTab,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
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
                    'EKSPLORASI LEMARI',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kategori Pilihan',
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
              InkWell(
                onTap: () {
                  if (onPindahTab != null) {
                    onPindahTab!(1, 'Wanita');
                  } else {
                    c.pilihKategori(null);
                  }
                },
                child: Row(
                  children: const [
                    Text(
                      'LIHAT SEMUA',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: TemaAplikasi.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2x2 Grid Kategori Pilihan dengan Foto Editorial (cek-beranda.html)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.75, // Aspek rasio 3:4 sesuai cek-beranda.html
            children: [
              KartuKategoriFoto(
                '01 // ESENSIAL',
                'Atasan & Kemeja',
                FotoDummy.katAtasan,
                'Atasan',
                'Wanita',
                c: c,
                onPindahTab: onPindahTab,
              ),
              KartuKategoriFoto(
                '02 // TAILORING',
                'Bawahan & Celana',
                FotoDummy.katBawahan,
                'Bawahan',
                'Pria',
                c: c,
                onPindahTab: onPindahTab,
              ),
              KartuKategoriFoto(
                '03 // SUITING',
                'Outerwear & Jas',
                FotoDummy.katOuterwear,
                'Atasan',
                'Wanita',
                c: c,
                onPindahTab: onPindahTab,
              ),
              KartuKategoriFoto(
                '04 // AKSESORI',
                'Kulit & Tas',
                FotoDummy.katAksesori,
                'Aksesori',
                'Aksesori',
                c: c,
                onPindahTab: onPindahTab,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class KartuKategoriFoto extends StatelessWidget {
  final KatalogController c;
  final void Function(int tabIndeks, String? storyAwal)? onPindahTab;
  final String kode;
  final String judul;
  final String urlFoto;
  final String targetKat;
  final String targetStory;
  const KartuKategoriFoto(
    this.kode,
    this.judul,
    this.urlFoto,
    this.targetKat,
    this.targetStory, {
    super.key,
    required this.c,
    required this.onPindahTab,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (onPindahTab != null) {
          onPindahTab!(1, targetStory);
        } else {
          c.pilihStoryBerdasarkanLabel(targetStory);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: TemaAplikasi.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FotoDummy.bangunGambar(
              url: urlFoto,
              fit: BoxFit.cover,
              cacheWidth: 720,
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0x22000000),
                    Color(0xCC000000),
                  ],
                  stops: [0.4, 0.7, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kode,
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE5E2E1),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
