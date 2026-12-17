import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../pembayaran_repository.dart';

class MuatPesananPembayaran {
  final PembayaranRepository _repo;
  const MuatPesananPembayaran(this._repo);

  Future<Hasil<Pesanan>> call(int pesananId) => _repo.rincianPesanan(pesananId);
}
