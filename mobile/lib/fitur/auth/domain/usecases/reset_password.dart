import '../../../../core/hasil.dart';
import '../auth_repository.dart';

/// Langkah 1: kirim kode ke email.
class KirimKodeReset {
  final AuthRepository _repo;
  const KirimKodeReset(this._repo);

  Future<Hasil<String>> call(String email) =>
      _repo.kirimKodeReset(email.trim());
}

/// Langkah 2: ganti password memakai kode.
class GantiPasswordDenganKode {
  final AuthRepository _repo;
  const GantiPasswordDenganKode(this._repo);

  Future<Hasil<String>> call({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  }) => _repo.resetPassword(
    email: email.trim(),
    kode: kode.trim(),
    password: password,
    konfirmasiPassword: konfirmasiPassword,
  );
}
