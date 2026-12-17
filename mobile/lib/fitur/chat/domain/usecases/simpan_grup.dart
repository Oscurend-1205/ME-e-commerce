import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../chat_repository.dart';

/// Buat grup baru, atau tambah anggota ke grup ([grupId] diisi).
class SimpanGrup {
  final ChatRepository _repo;
  const SimpanGrup(this._repo);

  Future<Hasil<PercakapanChat>> call({
    required String nama,
    required List<int> anggotaIds,
    int? grupId,
  }) => grupId != null
      ? _repo.tambahAnggota(grupId, anggotaIds)
      : _repo.buatGrup(nama, anggotaIds);
}
