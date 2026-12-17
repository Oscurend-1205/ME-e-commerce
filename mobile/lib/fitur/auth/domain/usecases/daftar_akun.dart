import '../../../../core/hasil.dart';
import '../auth_repository.dart';
import '../sesi_pengguna.dart';

class DaftarAkun {
  final AuthRepository _repo;
  const DaftarAkun(this._repo);

  Future<Hasil<HasilAutentikasi>> call({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
  }) => _repo.daftar(
    nama: nama.trim(),
    email: email.trim(),
    password: password,
    noTelp: noTelp.trim(),
  );
}
