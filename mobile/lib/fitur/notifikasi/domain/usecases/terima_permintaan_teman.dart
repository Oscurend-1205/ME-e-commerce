import '../../../../core/hasil.dart';
import '../notifikasi_repository.dart';

class TerimaPermintaanTeman {
  final NotifikasiRepository _repo;
  const TerimaPermintaanTeman(this._repo);

  Future<Hasil<String>> call(int permintaanId) => _repo.terima(permintaanId);
}
