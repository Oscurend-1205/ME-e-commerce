import '../../../../core/hasil.dart';
import '../katalog_repository.dart';

class MuatJumlahItemKeranjang {
  final KatalogRepository _repo;
  const MuatJumlahItemKeranjang(this._repo);

  Future<Hasil<int>> call() => _repo.jumlahItemKeranjang();
}
