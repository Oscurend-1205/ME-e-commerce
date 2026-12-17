import '../../../../core/hasil.dart';
import '../../../../models/lookbook.dart';
import '../aturan_lookbook.dart';
import '../lookbook_repository.dart';

class MuatLookbook {
  final LookbookRepository _repo;
  const MuatLookbook(this._repo);

  /// Edisi terurut menurut `urutan`.
  Future<Hasil<List<LookbookItem>>> call() async {
    final hasil = await _repo.ambil();
    return switch (hasil) {
      Sukses(data: final d) => Sukses(AturanLookbook.urutkan(d)),
      Gagal() => hasil,
    };
  }
}
