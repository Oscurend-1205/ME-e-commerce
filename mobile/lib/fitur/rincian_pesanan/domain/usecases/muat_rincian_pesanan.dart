import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../rincian_pesanan_repository.dart';

class MuatRincianPesanan {
  final RincianPesananRepository _repo;
  const MuatRincianPesanan(this._repo);

  Future<Hasil<Pesanan>> call(int id) => _repo.rincian(id);
}
