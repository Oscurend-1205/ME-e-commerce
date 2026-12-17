import '../../../../core/hasil.dart';
import '../../../../models/alamat.dart';
import '../alamat_repository.dart';

class JadikanAlamatUtama {
  final AlamatRepository _repo;
  const JadikanAlamatUtama(this._repo);

  Future<Hasil<void>> call(Alamat alamat) => _repo.jadikanUtama(alamat);
}

class HapusAlamat {
  final AlamatRepository _repo;
  const HapusAlamat(this._repo);

  Future<Hasil<void>> call(Alamat alamat) => _repo.hapus(alamat);
}
