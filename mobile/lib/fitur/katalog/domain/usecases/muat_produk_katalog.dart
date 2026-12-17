import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../katalog_repository.dart';

class MuatProdukKatalog {
  final KatalogRepository _repo;
  const MuatProdukKatalog(this._repo);

  List<Produk>? tersimpan({String? kategori, String? cari}) =>
      _repo.produkTersimpan(kategori: kategori, cari: cari);

  Future<Hasil<List<Produk>>> call({
    String? kategori,
    String? cari,
    bool paksa = false,
  }) => _repo.muatProduk(kategori: kategori, cari: cari, paksa: paksa);
}
