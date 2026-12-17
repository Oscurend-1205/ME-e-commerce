import '../../../core/hasil.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../../../services/state_katalog.dart';
import '../domain/katalog_repository.dart';

/// Implementasi memakai [StateKatalog] (cache + penggabungan request) dan
/// [LayananApi] (Dio, cache SQLite offline-first).
class KatalogRepositoryImpl implements KatalogRepository {
  final StateKatalog _toko;
  const KatalogRepositoryImpl(this._toko);

  @override
  List<Produk>? produkTersimpan({String? kategori, String? cari}) =>
      _toko.produkTersimpan(kategori: kategori, cari: cari);

  @override
  Future<Hasil<List<Produk>>> muatProduk({
    String? kategori,
    String? cari,
    bool paksa = false,
  }) async {
    final hasil = await _toko.muatProduk(
      kategori: kategori,
      cari: cari,
      paksa: paksa,
    );
    if (hasil.berhasil) return Sukses(hasil.produk!);
    return Gagal(hasil.pesanGalat, kode: hasil.kodeGalat);
  }

  @override
  List<HeroBannerModel> get heroBannerTersimpan => _toko.heroBanner;

  @override
  Future<List<HeroBannerModel>?> muatHeroBanner() => _toko.muatHeroBanner();

  @override
  Future<Hasil<int>> jumlahItemKeranjang() async {
    final respon = await LayananApi.ambilKeranjang();
    if (respon.berhasil && respon.data != null) {
      final data = respon.data as Map<String, dynamic>;
      final List items = data['items'] is List ? data['items'] as List : [];
      final total = items.fold<int>(0, (sum, item) {
        final j = item['jumlah'];
        return sum + (j is int ? j : int.tryParse(j.toString()) ?? 1);
      });
      return Sukses(total);
    }
    return Gagal(respon.message, kode: respon.code);
  }
}
