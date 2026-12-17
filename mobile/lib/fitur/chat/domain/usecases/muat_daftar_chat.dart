import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../chat_repository.dart';

/// Hasil muat bersamaan daftar percakapan dan daftar teman.
class DaftarChat {
  final Hasil<List<PercakapanChat>> percakapan;
  final Hasil<List<ProfilChat>> teman;

  const DaftarChat({required this.percakapan, required this.teman});
}

class MuatDaftarChat {
  final ChatRepository _repo;
  const MuatDaftarChat(this._repo);

  Future<DaftarChat> call() async {
    final hasil = await Future.wait([
      _repo.daftarPercakapan(),
      _repo.daftarTeman(),
    ]);
    return DaftarChat(
      percakapan: hasil[0] as Hasil<List<PercakapanChat>>,
      teman: hasil[1] as Hasil<List<ProfilChat>>,
    );
  }
}
