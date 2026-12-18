import 'package:material_ui/material_ui.dart';

import '../../../models/produk.dart';
import '../../../theme.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/lencana_label_produk.dart';
import '../domain/aturan_katalog.dart';
import 'aksi_produk_katalog.dart';

/// Kartu produk editorial (grid 2 kolom atau daftar 1 kolom).
class KartuEditorial extends StatelessWidget {
  final Produk produk;
  final bool isPria;
  final bool isGrid;
  final bool favorit;
  final AksiProdukKatalog aksi;
  const KartuEditorial({
    super.key,
    required this.produk,
    required this.isPria,
    required this.isGrid,
    required this.favorit,
    required this.aksi,
  });

  /// Foto kartu: mengisi sisa tinggi pada grid (tinggi sel terbatas), atau berrasio 4:5
  /// pada daftar yang tingginya bebas.
  Widget _bungkusFotoKartu(bool isGrid, Widget foto) => isGrid
      ? Expanded(child: foto)
      : AspectRatio(aspectRatio: 4 / 5, child: foto);

  @override
  Widget build(BuildContext context) {
    final isFav = favorit;
    final foto = FotoDummy.untukProduk(produk);
    final colorName = AturanKatalog.namaWarna(produk, isPria: isPria);

    // Tinggi sel grid tetap; batasi pembesaran font sistem agar teks tak meluap.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: 1.15),
      ),
      child: GestureDetector(
        onTap: () => aksi.bukaRincian(produk),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.divider, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Grid: foto mengisi sisa tinggi sel (teks di bawahnya tak pernah meluap).
              // Daftar tinggi bebas: foto tetap berrasio 4:5.
              _bungkusFotoKartu(
                isGrid,
                Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: TemaAplikasi.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: FotoDummy.bangunGambar(
                        url: foto,
                        fit: BoxFit.cover,
                        cacheWidth: 1080,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: InkWell(
                        onTap: () => aksi.toggleWishlist(produk),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            size: 16,
                            color: isFav
                                ? TemaAplikasi.errorColor
                                : TemaAplikasi.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isPria
                          ? const Color(0xFF1C1B1B)
                          : const Color(0xFF1A1A1A),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: TemaAplikasi.borderGray,
                        width: 0.5,
                      ),
                    ),
                  ),
                  if (isPria) ...[
                    const SizedBox(width: 4),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF5F5E5E),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      colorName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w500,
                        color: TemaAplikasi.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                produk.nama,
                style: TextStyle(
                  fontSize: isGrid ? 14 : 17,
                  fontWeight: FontWeight.w500,
                  color: TemaAplikasi.primary,
                  height: 1.25,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (produk.hargaCoretValid != null)
                          Text(
                            formatRupiah(produk.hargaCoretValid!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: TemaAplikasi.mutedGray,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: TemaAplikasi.mutedGray,
                            ),
                          ),
                        Text(
                          formatRupiah(produk.harga),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isGrid ? 13 : 15,
                            fontWeight: FontWeight.w600,
                            color: TemaAplikasi.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Terjual ${AturanKatalog.jumlahTerjual(produk)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: TemaAplikasi.mutedGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Logo label di kanan bawah kartu.
                  if (produk.labelTampil.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < produk.labelTampil.length; i++) ...[
                          if (i > 0) const SizedBox(height: 4),
                          LencanaLabelProduk(kode: produk.labelTampil[i]),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
