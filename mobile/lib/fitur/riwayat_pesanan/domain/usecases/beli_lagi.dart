import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../riwayat_pesanan_repository.dart';

/// Memasukkan ulang seluruh item pesanan ke tas.
/// Sukses berisi jumlah item yang berhasil dimasukkan.
class BeliLagi {
  final RiwayatPesananRepository _repo;
  const BeliLagi(this._repo);

  Future<Hasil<int>> call(Pesanan pesanan) async {
    final items = pesanan.detail ?? [];
    if (items.isEmpty) {
      return const Gagal('Detail produk tidak tersedia untuk dipesan ulang.');
    }
    var berhasil = 0;
    for (final item in items) {
      final produkId = item.produkId;
      final varianId = item.varianId;
      if (produkId == null || varianId == null) continue;
      final r = await _repo.tambahKeKeranjang(
        produkId: produkId,
        varianId: varianId,
        jumlah: item.jumlah > 0 ? item.jumlah : 1,
      );
      if (r is Sukses) berhasil++;
    }
    return Sukses(berhasil);
  }
}
