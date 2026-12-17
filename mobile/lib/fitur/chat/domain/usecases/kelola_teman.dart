import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../aturan_chat.dart';
import '../chat_repository.dart';

class BukaPercakapanPribadi {
  final ChatRepository _repo;
  const BukaPercakapanPribadi(this._repo);

  Future<Hasil<PercakapanChat>> call(ProfilChat teman) =>
      _repo.bukaPercakapanPribadi(teman.id);
}

class HapusTeman {
  final ChatRepository _repo;
  const HapusTeman(this._repo);

  /// Sukses/Gagal sama-sama membawa pesan server untuk ditampilkan.
  Future<Hasil<String>> call(ProfilChat teman) => _repo.hapusTeman(teman.id);
}

class CariProfilChat {
  final ChatRepository _repo;
  const CariProfilChat(this._repo);

  Future<Hasil<ProfilChat>> call(String kode) => _repo.cariProfil(kode);
}

/// Terima permintaan yang masuk, atau kirim permintaan pertemanan baru.
class AksiPermintaanTeman {
  final ChatRepository _repo;
  const AksiPermintaanTeman(this._repo);

  Future<Hasil<String>> call(ProfilChat profil) =>
      AturanChat.menerimaPermintaan(profil)
      ? _repo.terimaPermintaan(profil.permintaanId!)
      : _repo.kirimPermintaan(profil.kodeProfil);
}
