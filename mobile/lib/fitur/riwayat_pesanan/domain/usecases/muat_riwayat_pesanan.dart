import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../riwayat_pesanan_repository.dart';

class MuatRiwayatPesanan {
  final RiwayatPesananRepository _repo;
  const MuatRiwayatPesanan(this._repo);

  Future<Hasil<List<Pesanan>>> call() => _repo.daftar();
}
