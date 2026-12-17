import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../chat_repository.dart';

class JadikanAdminGrup {
  final ChatRepository _repo;
  const JadikanAdminGrup(this._repo);

  Future<Hasil<PercakapanChat?>> call(int grupId, int anggotaId) =>
      _repo.jadikanAdmin(grupId, anggotaId);
}

class UbahProfilGrup {
  final ChatRepository _repo;
  const UbahProfilGrup(this._repo);

  Future<Hasil<PercakapanChat?>> call(
    int grupId, {
    String? nama,
    List<int>? fotoBytes,
    String? fotoNama,
    List<int>? latarBytes,
    String? latarNama,
    bool hapusFoto = false,
    bool hapusLatar = false,
  }) => _repo.ubahProfilGrup(
    grupId,
    nama: nama,
    fotoBytes: fotoBytes,
    fotoNama: fotoNama,
    latarBytes: latarBytes,
    latarNama: latarNama,
    hapusFoto: hapusFoto,
    hapusLatar: hapusLatar,
  );
}

class KeluarGrup {
  final ChatRepository _repo;
  const KeluarGrup(this._repo);

  Future<Hasil<void>> call(int grupId) => _repo.keluarGrup(grupId);
}
