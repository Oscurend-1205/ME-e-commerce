import '../../../../core/hasil.dart';
import '../auth_repository.dart';
import '../sesi_pengguna.dart';

/// Menyimpan nama & telepon; sukses berisi sesi yang sudah diperbarui.
class LengkapiProfil {
  final AuthRepository _repo;
  const LengkapiProfil(this._repo);

  Future<Hasil<SesiPengguna>> call(
    SesiPengguna sesi, {
    required String nama,
    required String noTelp,
  }) async {
    final n = nama.trim();
    final t = noTelp.trim();
    final hasil = await _repo.perbaruiProfil(nama: n, noTelp: t);
    return switch (hasil) {
      Sukses() => Sukses(sesi.denganProfil(nama: n, noTelp: t)),
      Gagal(:final pesan, :final kode) => Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal menyimpan profil.',
        kode: kode,
      ),
    };
  }
}
