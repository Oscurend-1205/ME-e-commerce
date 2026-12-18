import 'package:material_ui/material_ui.dart';

/// Lencana label produk (Eksklusif, Populer, Flash Sale) berupa logo gambar.
///
/// Aset ringan (sudah dipangkas & dikecilkan) ada di `assets/images/tag-produk/kecil/`;
/// berkas aslinya beresolusi besar dan tidak ikut dibundel.
class LencanaLabelProduk extends StatelessWidget {
  final String kode;

  /// Lebar logo berbentuk lebar (Flash Sale, Populer). Eksklusif berbentuk
  /// persegi sehingga diberi lebar proporsional agar tampak seimbang.
  final double lebar;

  const LencanaLabelProduk({super.key, required this.kode, this.lebar = 56});

  // kode -> (berkas, rasio lebar:tinggi, faktor lebar, teks semantik)
  static const _logo = <String, _Logo>{
    'eksklusif': _Logo(
      'assets/images/tag-produk/kecil/eksklusif.png',
      0.99,
      0.55,
      'Eksklusif',
    ),
    'populer': _Logo(
      'assets/images/tag-produk/kecil/populer.png',
      2.61,
      1.0,
      'Produk populer',
    ),
    'flash_sale': _Logo(
      'assets/images/tag-produk/kecil/flash-sale.png',
      2.26,
      1.0,
      'Flash sale',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final logo = _logo[kode];
    if (logo == null) return const SizedBox.shrink();

    final w = lebar * logo.faktorLebar;
    final h = w / logo.rasio;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.asset(
      logo.berkas,
      width: w,
      height: h,
      fit: BoxFit.contain,
      alignment: Alignment.centerRight,
      filterQuality: FilterQuality.medium,
      cacheWidth: (w * dpr).ceil(),
      semanticLabel: logo.semantik,
      excludeFromSemantics: false,
    );
  }
}

class _Logo {
  final String berkas;
  final double rasio;
  final double faktorLebar;
  final String semantik;

  const _Logo(this.berkas, this.rasio, this.faktorLebar, this.semantik);
}
