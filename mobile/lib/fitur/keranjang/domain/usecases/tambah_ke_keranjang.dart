import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../keranjang_repository.dart';

class TambahKeKeranjang {
  final KeranjangRepository _repo;
  const TambahKeKeranjang(this._repo);

  Future<Hasil<Produk>> ambilProdukLengkap(int id) => _repo.rincianProduk(id);

  /// Produk tanpa varian dikirim dengan `varianId` 0 (aturan API).
  Future<Hasil<void>> call({
    required int produkId,
    int varianId = 0,
    int jumlah = 1,
  }) {
    return _repo.tambah(produkId: produkId, varianId: varianId, jumlah: jumlah);
  }
}
