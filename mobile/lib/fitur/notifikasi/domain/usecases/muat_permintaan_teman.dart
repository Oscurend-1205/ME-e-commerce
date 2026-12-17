import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../notifikasi_repository.dart';

class MuatPermintaanTeman {
  final NotifikasiRepository _repo;
  const MuatPermintaanTeman(this._repo);

  Future<Hasil<List<PermintaanTeman>>> call() => _repo.permintaanMasuk();
}
