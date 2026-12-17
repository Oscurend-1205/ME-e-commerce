import '../../../../core/hasil.dart';
import '../akun_repository.dart';

class HapusAkun {
  final AkunRepository _repo;
  const HapusAkun(this._repo);

  Future<Hasil<void>> call(String password) => _repo.hapusAkun(password);
}
