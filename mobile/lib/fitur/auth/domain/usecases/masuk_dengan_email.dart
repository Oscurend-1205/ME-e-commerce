import '../../../../core/hasil.dart';
import '../auth_repository.dart';
import '../sesi_pengguna.dart';

class MasukDenganEmail {
  final AuthRepository _repo;
  const MasukDenganEmail(this._repo);

  Future<Hasil<HasilAutentikasi>> call({
    required String email,
    required String password,
  }) => _repo.masuk(email: email.trim(), password: password);
}
