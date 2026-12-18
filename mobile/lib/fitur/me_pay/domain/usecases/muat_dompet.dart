import '../../../../core/hasil.dart';
import '../dompet_me_pay.dart';
import '../me_pay_repository.dart';

class MuatDompet {
  final MePayRepository _repo;
  const MuatDompet(this._repo);

  Future<Hasil<DompetMePay>> call() async {
    final hasil = await _repo.dompet();
    if (hasil case Gagal(:final pesan, :final kode)) {
      return Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal memuat saldo ME Pay.',
        kode: kode,
      );
    }
    return hasil;
  }
}
