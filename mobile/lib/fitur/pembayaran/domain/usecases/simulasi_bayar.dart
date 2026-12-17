import '../../../../core/hasil.dart';
import '../pembayaran_repository.dart';

/// Simulasi pembayaran (hanya mode dev/UTS): menandai pesanan 'dibayar'.
class SimulasiBayar {
  final PembayaranRepository _repo;
  const SimulasiBayar(this._repo);

  Future<Hasil<void>> call(int pesananId) =>
      _repo.ubahStatus(pesananId, 'dibayar');
}
