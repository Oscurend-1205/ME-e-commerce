import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../lacak_pengiriman_repository.dart';

/// Mengambil data terbaru pesanan yang sedang dilacak.
class MuatUlangPesanan {
  final LacakPengirimanRepository _repo;
  const MuatUlangPesanan(this._repo);

  Future<Hasil<Pesanan>> call(int id) => _repo.rincian(id);
}
