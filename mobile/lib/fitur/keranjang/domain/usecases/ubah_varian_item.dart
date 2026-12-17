import '../../../../core/hasil.dart';
import '../keranjang_repository.dart';

class UbahVarianItem {
  final KeranjangRepository _repo;
  const UbahVarianItem(this._repo);

  Future<Hasil<void>> call(
    int itemId, {
    required int varianId,
    required int jumlah,
  }) {
    return _repo.ubahVarian(itemId, varianId: varianId, jumlah: jumlah);
  }
}
