import '../../../core/hasil.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';

/// Kontrak sumber data katalog (produk, hero banner, badge tas).
abstract class KatalogRepository {
  /// Produk dari cache (null bila belum pernah dimuat) untuk stale-while-revalidate.
  List<Produk>? produkTersimpan({String? kategori, String? cari});

  /// Muat produk dari server. `Gagal.kode` membawa kode galat (mis. `TIMEOUT`).
  Future<Hasil<List<Produk>>> muatProduk({
    String? kategori,
    String? cari,
    bool paksa = false,
  });

  /// Hero banner yang sudah ada di cache (kosong bila belum ada).
  List<HeroBannerModel> get heroBannerTersimpan;

  /// Hero banner dari server; null bila gagal/kosong.
  Future<List<HeroBannerModel>?> muatHeroBanner();

  /// Total kuantitas item di tas belanja (untuk badge).
  Future<Hasil<int>> jumlahItemKeranjang();
}
