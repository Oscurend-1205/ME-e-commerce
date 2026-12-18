import 'package:material_ui/material_ui.dart';

import '../../../enums.dart';
import '../../../models/produk.dart';
import '../../../widgets/kartu_produk.dart';
import '../../../widgets/widget_keadaan.dart';
import 'aksi_produk_katalog.dart';
import 'katalog_controller.dart';

/// Grid 2 kolom produk (Beranda "Baru Tiba" & hasil pencarian).
class DaftarProdukKoleksi extends StatelessWidget {
  final KatalogController c;
  final List<Produk> items;
  final AksiProdukKatalog aksi;
  const DaftarProdukKoleksi({
    super.key,
    required this.c,
    required this.items,
    required this.aksi,
  });

  @override
  Widget build(BuildContext context) {
    if (c.keadaan == KeadaanMuat.memuat) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: WidgetMemuat(),
      );
    }

    if (c.keadaan == KeadaanMuat.galat && items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: WidgetGalat(
          jenisGalat: c.jenisGalat,
          pesan: c.pesanGalat.isNotEmpty
              ? c.pesanGalat
              : 'Gagal memuat koleksi produk. Silakan coba lagi.',
          onCobaLagi: c.muatData,
        ),
      );
    }

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: WidgetKosong(
          ikon: Icons.inventory_2_outlined,
          pesan: 'Belum ada produk untuk koleksi ini.',
          saranAksi: 'Lihat Koleksi Terbaru',
          onAksi: () => c.pilihStoryBerdasarkanLabel('Wanita'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 20,
          childAspectRatio: 0.51,
        ),
        itemBuilder: (context, index) {
          final produk = items[index];
          return KartuProduk(
            produk: produk,
            isWishlist: c.wishlistIds.contains(produk.id),
            onToggleWishlist: () => aksi.toggleWishlist(produk),
            onTambahKeranjang: () => aksi.tambahKeranjang(produk),
            onTap: () => aksi.bukaRincian(produk),
          );
        },
      ),
    );
  }
}
