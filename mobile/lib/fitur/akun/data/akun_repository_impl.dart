import '../../../core/hasil.dart';
import '../../../services/layanan_api.dart';
import '../domain/akun_repository.dart';

/// Implementasi memakai [LayananApi] (Dio).
class AkunRepositoryImpl implements AkunRepository {
  const AkunRepositoryImpl();

  @override
  Future<Hasil<void>> logout() async {
    final r = await LayananApi.logout();
    return r.berhasil
        ? const Sukses<void>(null)
        : Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<void>> hapusAkun(String password) async {
    final r = await LayananApi.hapusAkun(password);
    return r.berhasil
        ? const Sukses<void>(null)
        : Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<String?>> unggahFotoProfil(String pathFile) async {
    final r = await LayananApi.unggahFotoProfil(pathFile);
    if (r.berhasil && r.data is Map) {
      final data = Map<String, dynamic>.from(r.data as Map);
      return Sukses(data['foto']?.toString());
    }
    return Gagal(r.message, kode: r.code);
  }
}
