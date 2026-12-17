import '../../../../core/hasil.dart';
import '../akun_repository.dart';

class KeluarAkun {
  final AkunRepository _repo;
  const KeluarAkun(this._repo);

  Future<Hasil<void>> call() => _repo.logout();
}
