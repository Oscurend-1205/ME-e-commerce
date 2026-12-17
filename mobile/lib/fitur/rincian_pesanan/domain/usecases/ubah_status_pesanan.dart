import '../../../../core/hasil.dart';
import '../rincian_pesanan_repository.dart';

class UbahStatusPesanan {
  final RincianPesananRepository _repo;
  const UbahStatusPesanan(this._repo);

  Future<Hasil<void>> call(int id, String statusBaru) =>
      _repo.ubahStatus(id, statusBaru);
}
