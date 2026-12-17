import '../../../../core/hasil.dart';
import '../keranjang_repository.dart';

class UbahJumlahItem {
  final KeranjangRepository _repo;
  const UbahJumlahItem(this._repo);

  /// Jumlah minimal 1; menghapus item memakai [HapusItemKeranjang].
  Future<Hasil<void>> call(int itemId, int jumlah) async {
    if (jumlah < 1) return const Gagal('Jumlah minimal 1.');
    return _repo.ubahJumlah(itemId, jumlah);
  }
}
