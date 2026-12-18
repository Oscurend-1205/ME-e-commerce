import '../../../../core/hasil.dart';
import '../checkout_repository.dart';
import '../promo_dipakai.dart';

class CekKodePromo {
  final CheckoutRepository _repo;
  const CekKodePromo(this._repo);

  Future<Hasil<PromoDipakai>> call(String kode, List<int> itemIds) {
    final bersih = kode.trim().toUpperCase();
    if (bersih.isEmpty) {
      return Future.value(const Gagal('Masukkan kode promo.'));
    }
    return _repo.cekPromo(kode: bersih, itemIds: itemIds);
  }
}
