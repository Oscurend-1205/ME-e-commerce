import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../produk_admin_repository.dart';

class MuatDaftarProduk {
  final ProdukAdminRepository _repo;
  const MuatDaftarProduk(this._repo);

  Future<Hasil<List<Produk>>> call() => _repo.daftar();
}
