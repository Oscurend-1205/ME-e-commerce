import 'package:flutter/foundation.dart';

import '../models/hero_banner.dart';
import '../models/produk.dart';
import 'layanan_api.dart';

/// Hasil pemuatan produk: daftar (bila berhasil) atau info galat.
class HasilMuatProduk {
  final List<Produk>? produk;
  final String kodeGalat;
  final String pesanGalat;

  const HasilMuatProduk.berhasil(List<Produk> this.produk)
    : kodeGalat = '',
      pesanGalat = '';

  const HasilMuatProduk.galat(this.kodeGalat, this.pesanGalat) : produk = null;

  bool get berhasil => produk != null;
}

/// Penyimpanan data katalog yang dibagi seluruh layar (Provider).
///
/// - Cache per kombinasi kategori + kata kunci, sehingga membuka ulang
///   Beranda/Jelajah langsung menampilkan data tanpa spinner
///   (stale-while-revalidate: data lama tampil dulu, lalu disegarkan).
/// - Request yang identik dan masih berjalan digabung menjadi satu.
class StateKatalog extends ChangeNotifier {
  final Map<String, List<Produk>> _cacheProduk = {};
  final Map<String, Future<HasilMuatProduk>> _sedangBerjalan = {};
  List<HeroBannerModel> _heroBanner = const [];
  Future<List<HeroBannerModel>?>? _heroSedangBerjalan;

  List<HeroBannerModel> get heroBanner => _heroBanner;

  static String _kunci(String? kategori, String? cari) =>
      '${kategori ?? ''}|${(cari ?? '').toLowerCase()}';

  /// Data produk dari cache (null bila belum pernah dimuat).
  List<Produk>? produkTersimpan({String? kategori, String? cari}) =>
      _cacheProduk[_kunci(kategori, cari)];

  /// Ambil produk dari server dan perbarui cache.
  Future<HasilMuatProduk> muatProduk({String? kategori, String? cari}) {
    final kunci = _kunci(kategori, cari);
    return _sedangBerjalan[kunci] ??= _ambilProduk(kunci, kategori, cari)
        .whenComplete(() => _sedangBerjalan.remove(kunci));
  }

  Future<HasilMuatProduk> _ambilProduk(
    String kunci,
    String? kategori,
    String? cari,
  ) async {
    final respon = await LayananApi.ambilProduk(kategori: kategori, cari: cari);
    if (!respon.berhasil) {
      return HasilMuatProduk.galat(respon.code, respon.message);
    }
    final mentah = respon.data is List ? respon.data as List : const [];
    final daftar = mentah
        .map((e) => Produk.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cacheProduk[kunci] = daftar;
    return HasilMuatProduk.berhasil(daftar);
  }

  /// Ambil hero banner; mengembalikan null bila gagal/kosong.
  Future<List<HeroBannerModel>?> muatHeroBanner() {
    return _heroSedangBerjalan ??= _ambilHeroBanner().whenComplete(
      () => _heroSedangBerjalan = null,
    );
  }

  Future<List<HeroBannerModel>?> _ambilHeroBanner() async {
    final respon = await LayananApi.ambilHeroBanner();
    if (!respon.berhasil || respon.data is! List) return null;
    final daftar = (respon.data as List)
        .map((e) => HeroBannerModel.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    if (daftar.isEmpty) return null;
    _heroBanner = daftar;
    notifyListeners();
    return daftar;
  }

  /// Buang seluruh cache (mis. setelah logout atau perubahan data besar).
  void bersihkan() {
    _cacheProduk.clear();
    _heroBanner = const [];
    notifyListeners();
  }
}
