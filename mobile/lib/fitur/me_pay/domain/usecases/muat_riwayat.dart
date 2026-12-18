import '../../../../core/hasil.dart';
import '../dompet_me_pay.dart';
import '../me_pay_repository.dart';

class MuatRiwayat {
  final MePayRepository _repo;
  const MuatRiwayat(this._repo);

  Future<Hasil<RiwayatMePay>> call({int halaman = 1}) async {
    final hasil = await _repo.riwayat(halaman: halaman);
    if (hasil case Gagal(:final pesan, :final kode)) {
      return Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal memuat riwayat ME Pay.',
        kode: kode,
      );
    }
    return hasil;
  }
}
