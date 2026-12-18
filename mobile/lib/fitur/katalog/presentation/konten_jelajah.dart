import 'package:material_ui/material_ui.dart';

import '../../../enums.dart';
import '../../../theme.dart';
import '../../../widgets/widget_keadaan.dart';
import '../domain/aturan_katalog.dart';
import 'aksi_produk_katalog.dart';
import 'katalog_controller.dart';
import 'daftar_produk_koleksi.dart';
import 'kartu_editorial.dart';
import 'modal_katalog.dart';

/// Konten tab Jelajah: hasil pencarian, katalog Pria, atau daftar produk.
class KontenJelajah extends StatelessWidget {
  final KatalogController c;
  final AksiProdukKatalog aksi;
  const KontenJelajah({super.key, required this.c, required this.aksi});

  @override
  Widget build(BuildContext context) {
    if (c.tampilkanPencarian && c.cariController.text.isNotEmpty) {
      return HasilPencarian(c: c, aksi: aksi);
    }

    if (c.storyTerpilih == 'Pria') {
      return KatalogPria(c: c, aksi: aksi);
    }

    // Semua kategori fungsional (Atasan & Kemeja, Bawahan & Celana,
    // Outerwear & Jas, Kulit & Tas) memakai daftar produk yang sama;
    // filter kategori sudah diterapkan server-side lewat kategoriTerpilih.
    return DaftarProdukKatalog(c: c, isPria: false, aksi: aksi);
  }
}

class HasilPencarian extends StatelessWidget {
  final KatalogController c;
  final AksiProdukKatalog aksi;
  const HasilPencarian({super.key, required this.c, required this.aksi});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HASIL PENCARIAN // "${c.cariController.text}"',
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                ),
              ),
              Text(
                '${c.daftarProduk.length} PRODUK',
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                  color: TemaAplikasi.secondary,
                ),
              ),
            ],
          ),
        ),
        DaftarProdukKoleksi(c: c, items: c.daftarProduk, aksi: aksi),
      ],
    );
  }
}

/// Katalog khusus Pria (cek-katalogPria.html).
class KatalogPria extends StatelessWidget {
  final KatalogController c;
  final AksiProdukKatalog aksi;
  const KatalogPria({super.key, required this.c, required this.aksi});

  @override
  Widget build(BuildContext context) {
    final produkTerfilter = c.produkTerfilter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Editorial Metadata & Heading (cek-katalogPria.html)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: TemaAplikasi.borderGray,
                      width: 0.8,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ÉDITION 2025 · CURATED',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.secondary,
                      ),
                    ),
                    Text(
                      '${produkTerfilter.length} PRODUK PILIHAN',
                      style: const TextStyle(
                        fontSize: 12,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w700,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Men’s Atelier',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w400,
                  letterSpacing: -0.5,
                  color: TemaAplikasi.primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Siluet tailoring modern, mantel wol struktural, kemeja poplin presisi, dan rajutan kasmir esensial untuk pria.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: TemaAplikasi.secondary,
                ),
              ),
            ],
          ),
        ),

        // 4. Horizontal Category Filter Chips (cek-katalogPria.html)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: AturanKatalog.chipsPria.map((chip) {
              final isSelected = c.subKategoriPria == chip;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () {
                    c.setSubKategoriPria(chip);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    color: isSelected
                        ? TemaAplikasi.primary
                        : TemaAplikasi.surfaceContainerLow,
                    child: Text(
                      chip,
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? TemaAplikasi.onPrimary
                            : TemaAplikasi.secondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // 5. Quick Controls Bar (cek-katalogPria.html)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: TemaAplikasi.borderGray,
                  width: 0.8,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => tampilkanModalFilter(context),
                  child: Row(
                    children: [
                      const Text(
                        'FILTER',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: TemaAplikasi.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        '(3)',
                        style: TextStyle(
                          fontSize: 12,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => tampilkanModalSort(context, c),
                  child: Row(
                    children: [
                      const Text(
                        'URUTKAN: ',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      Text(
                        c.urutan,
                        style: const TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.expand_more,
                        size: 16,
                        color: TemaAplikasi.primary,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.grid_view, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      color: c.modeGrid
                          ? TemaAplikasi.primary
                          : TemaAplikasi.mutedGray,
                      onPressed: () {
                        c.setModeGrid(true);
                      },
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.splitscreen, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      color: !c.modeGrid
                          ? TemaAplikasi.primary
                          : TemaAplikasi.mutedGray,
                      onPressed: () {
                        c.setModeGrid(false);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 6. Product Listing (2-Column Grid atau 1-Column Lookbook)
        DaftarProdukKatalog(c: c, isPria: true, aksi: aksi),

        // 7. Filosofi Desain (Quote Box)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            color: TemaAplikasi.surfaceContainerLow,
            child: Column(
              children: const [
                Text(
                  '"Kesederhanaan adalah tingkat kecanggihan tertinggi dalam tata busana pria."',
                  style: TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    height: 1.5,
                    color: TemaAplikasi.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  '— ME ATELIER HOMME',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// Listing produk (grid 2 kolom atau 1 kolom lookbook) dengan keadaan muat.
class DaftarProdukKatalog extends StatelessWidget {
  final KatalogController c;
  final bool isPria;
  final AksiProdukKatalog aksi;
  const DaftarProdukKatalog({
    super.key,
    required this.c,
    required this.isPria,
    required this.aksi,
  });

  @override
  Widget build(BuildContext context) {
    switch (c.keadaan) {
      case KeadaanMuat.memuat:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: WidgetMemuat(),
        );

      case KeadaanMuat.kosong:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: WidgetKosong(
            ikon: Icons.checkroom_outlined,
            pesan: 'Belum ada produk kurasi untuk kategori ini.',
            saranAksi: 'Tampilkan Semua Koleksi',
            onAksi: () {
              c.resetSubKategori(isPria: isPria);
            },
          ),
        );

      case KeadaanMuat.galat:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: WidgetGalat(
            jenisGalat: c.jenisGalat,
            pesan: c.pesanGalat,
            onCobaLagi: c.muatProduk,
          ),
        );

      case KeadaanMuat.berhasil:
        final produkList = c.produkTerfilter;

        if (produkList.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: WidgetKosong(
              ikon: Icons.search_off_outlined,
              pesan: 'Tidak ada produk yang cocok dengan filter yang dipilih.',
              saranAksi: 'Reset Filter',
              onAksi: () {
                c.resetSubKategori(isPria: isPria);
              },
            ),
          );
        }

        if (c.modeGrid) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: produkList.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
                childAspectRatio: 0.54,
              ),
              itemBuilder: (context, index) {
                final produk = produkList[index];
                return KartuEditorial(
                  produk: produk,
                  isPria: isPria,
                  isGrid: true,
                  favorit: c.wishlistIds.contains(produk.id),
                  aksi: aksi,
                );
              },
            ),
          );
        } else {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: produkList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final produk = produkList[index];
                return KartuEditorial(
                  produk: produk,
                  isPria: isPria,
                  isGrid: false,
                  favorit: c.wishlistIds.contains(produk.id),
                  aksi: aksi,
                );
              },
            ),
          );
        }
    }
  }
}
