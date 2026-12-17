import '../../../../core/hasil.dart';
import '../produk_admin_repository.dart';

class HapusProduk {
  final ProdukAdminRepository _repo;
  const HapusProduk(this._repo);

  Future<Hasil<void>> call(int id) => _repo.hapus(id);
}
