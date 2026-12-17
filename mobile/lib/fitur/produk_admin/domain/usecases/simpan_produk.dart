import '../../../../core/hasil.dart';
import '../aturan_produk_admin.dart';
import '../produk_admin_repository.dart';

/// Menyimpan produk: [id] null = tambah, selain itu = ubah.
class SimpanProduk {
  final ProdukAdminRepository _repo;
  const SimpanProduk(this._repo);

  Future<Hasil<void>> call(FormProdukInput input, {int? id}) =>
      _repo.simpan(id, AturanProdukAdmin.bangunPayload(input));
}
