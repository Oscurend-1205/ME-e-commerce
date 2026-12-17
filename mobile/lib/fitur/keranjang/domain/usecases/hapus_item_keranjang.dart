import '../../../../core/hasil.dart';
import '../../../../models/keranjang.dart';
import '../keranjang_repository.dart';

class HapusItemKeranjang {
  final KeranjangRepository _repo;
  const HapusItemKeranjang(this._repo);

  Future<Hasil<void>> call(int itemId) => _repo.hapus(itemId);

  /// Hapus semua [items] berurutan; kegagalan satu item tidak menghentikan sisanya.
  Future<void> semua(Iterable<ItemKeranjang> items) async {
    for (final item in items) {
      await _repo.hapus(item.id);
    }
  }
}
