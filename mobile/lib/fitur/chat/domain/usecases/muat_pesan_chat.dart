import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../chat_repository.dart';

/// Muat pesan: awal (50 terbaru), baru ([setelahId]) atau lama ([sebelumId]).
class MuatPesanChat {
  final ChatRepository _repo;
  const MuatPesanChat(this._repo);

  /// Jumlah halaman server; kurang dari ini berarti riwayat sudah habis.
  static const ukuranHalaman = 50;

  Future<Hasil<List<PesanChat>>> call(
    int percakapanId, {
    int? setelahId,
    int? sebelumId,
  }) => _repo.pesan(percakapanId, setelahId: setelahId, sebelumId: sebelumId);
}

class MuatStatusChat {
  final ChatRepository _repo;
  const MuatStatusChat(this._repo);

  Future<Hasil<StatusChat>> call(int percakapanId) =>
      _repo.status(percakapanId);
}

class MuatDetailPercakapan {
  final ChatRepository _repo;
  const MuatDetailPercakapan(this._repo);

  Future<Hasil<PercakapanChat>> call(int percakapanId) =>
      _repo.detail(percakapanId);
}
