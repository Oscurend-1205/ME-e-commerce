
import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../../../widgets/foto_dummy.dart';
import '../domain/aturan_katalog.dart';
import 'katalog_controller.dart';

/// Manifesto editorial / campaign showcase (Beranda).
class ManifestoEditorial extends StatelessWidget {
  final KatalogController c;
  const ManifestoEditorial({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      color: const Color(0xFF1C1B1B),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MANIFESTO DESAIN',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF868381),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'THE MONOCHROME CAPSULE',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '"Kesederhanaan adalah wujud kemewahan tertinggi. Setiap jahitan dirancang untuk ketahanan gaya lintas dekade."',
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: Color(0xFFE2E2E2),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // Foto Showcase 16:9 Sesuai cek-beranda.html
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: TemaAplikasi.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: FotoDummy.bangunGambar(
                url: FotoDummy.manifesto,
                fit: BoxFit.cover,
                cacheWidth: 1080,
              ),
            ),
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'EDISI KOLEKTOR',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFC8C6C5),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Vol. 04 / Autumn-Winter',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () {
                    c.pilihStory(AturanKatalog.storyLookbook);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: TemaAplikasi.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Text(
                    'JELAJAHI LOOKBOOK',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  label: const Icon(Icons.arrow_forward, size: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Curated editorial highlight (banner asimetris).
class CuratedEditorialHighlight extends StatelessWidget {
  final KatalogController c;
  const CuratedEditorialHighlight({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () {
          c.pilihKategori('Atasan');
        },
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Container(
            decoration: BoxDecoration(
              color: TemaAplikasi.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FotoDummy.bangunGambar(
                  url: FotoDummy.siluetBaru,
                  fit: BoxFit.cover,
                  cacheWidth: 1080,
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0x33000000),
                        Color(0xCC000000),
                      ],
                      stops: [0.35, 0.65, 1.0],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'SILUET BARU',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE5E2E1),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Garis Arsitektural',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Potongan tegas yang merayakan proporsi tubuh kontemporer.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFEEEEEE),
                        ),
                      ),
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

/// Pelayanan & garansi eksklusif (trust badges).
class PelayananEksklusif extends StatelessWidget {
  const PelayananEksklusif({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: TemaAplikasi.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      child: Column(
        children: [
          const Text(
            'STANDAR ME STUDIO',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 2.0,
              fontWeight: FontWeight.w600,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Pelayanan Eksklusif',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: TemaAplikasi.primary,
            ),
          ),
          const SizedBox(height: 18),
          ItemPelayanan(
            ikon: Icons.local_shipping_outlined,
            judul: 'Gratis Ongkir Seluruh Indonesia',
            deskripsi: 'Pengiriman ekspres tanpa minimum pembelian',
          ),
          const SizedBox(height: 10),
          ItemPelayanan(
            ikon: Icons.sync_alt,
            judul: 'Pengembalian 14 Hari Tanpa Syarat',
            deskripsi: 'Penukaran ukuran atau pengembalian dana mudah',
          ),
          const SizedBox(height: 10),
          ItemPelayanan(
            ikon: Icons.verified_outlined,
            judul: '100% Autentik & Dijamin',
            deskripsi: 'Dibuat dengan kurasi material standar couture',
          ),
        ],
      ),
    );
  }
}

class ItemPelayanan extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String deskripsi;
  const ItemPelayanan({
    super.key,
    required this.ikon,
    required this.judul,
    required this.deskripsi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TemaAplikasi.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: TemaAplikasi.borderGray.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: TemaAplikasi.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(ikon, size: 20, color: TemaAplikasi.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  deskripsi,
                  style: const TextStyle(
                    fontSize: 12,
                    color: TemaAplikasi.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Newsletter / VIP club editorial sign-up.
class NewsletterVip extends StatelessWidget {
  final KatalogController c;
  final VoidCallback onDaftar;
  const NewsletterVip({super.key, required this.c, required this.onDaftar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'ME PRIVÉ',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w700,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Dapatkan Akses Pratinjau Eksklusif',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: TemaAplikasi.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Jadilah yang pertama mengakses rilis terbatas dan lookbook privat setiap musim.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: TemaAplikasi.secondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    controller: c.emailVipController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.primary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Masukkan alamat email Anda',
                      hintStyle: const TextStyle(
                        color: TemaAplikasi.mutedGray,
                        fontSize: 12,
                      ),
                      fillColor: TemaAplikasi.surfaceContainerLow,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: onDaftar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TemaAplikasi.primary,
                    foregroundColor: TemaAplikasi.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  child: const Text(
                    'DAFTAR',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'PRIVASI ANDA TERJAMIN SEPENUHNYA',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.5,
              color: TemaAplikasi.mutedGray,
            ),
          ),
        ],
      ),
    );
  }
}