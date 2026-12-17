import '../../../../core/hasil.dart';
import '../beranda_repository.dart';

class TambahKeTas {
  final BerandaRepository _repo;
  const TambahKeTas(this._repo);

  Future<Hasil<void>> call({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) => _repo.tambahKeTas(
    produkId: produkId,
    varianId: varianId,
    jumlah: jumlah,
  );
}
