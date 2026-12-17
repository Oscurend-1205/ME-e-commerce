import '../../../../core/hasil.dart';
import '../pembayaran_repository.dart';

class BatalkanPesananBayar {
  final PembayaranRepository _repo;
  const BatalkanPesananBayar(this._repo);

  Future<Hasil<void>> call(int pesananId) =>
      _repo.ubahStatus(pesananId, 'dibatalkan');
}
