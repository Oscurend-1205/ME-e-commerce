import '../../../../core/hasil.dart';
import '../notifikasi_repository.dart';

class TolakPermintaanTeman {
  final NotifikasiRepository _repo;
  const TolakPermintaanTeman(this._repo);

  Future<Hasil<String>> call(int permintaanId) => _repo.tolak(permintaanId);
}
