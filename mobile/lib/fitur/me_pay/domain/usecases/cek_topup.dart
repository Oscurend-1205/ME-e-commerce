import '../../../../core/hasil.dart';
import '../me_pay_repository.dart';
import '../transaksi_me_pay.dart';

class CekTopUp {
  final MePayRepository _repo;
  const CekTopUp(this._repo);

  Future<Hasil<TransaksiMePay>> call(String referensi) =>
      _repo.cekTopUp(referensi);
}
