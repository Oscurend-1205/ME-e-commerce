import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../rincian_produk_repository.dart';

class MuatRincianProduk {
  final RincianProdukRepository _repo;
  const MuatRincianProduk(this._repo);

  Future<Hasil<Produk>> call(int produkId) => _repo.muat(produkId);
}
