import '../../../../core/hasil.dart';
import '../retur_repository.dart';

class AjukanRetur {
  final ReturRepository _repo;
  const AjukanRetur(this._repo);

  Future<Hasil<String>> call({
    required int pesananId,
    required String alasan,
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  }) => _repo.ajukan(
    pesananId: pesananId,
    alasan: alasan,
    keterangan: keterangan.trim(),
    namaBank: namaBank.trim(),
    nomorRekening: nomorRekening.trim(),
    namaPemilikRekening: namaPemilikRekening.trim(),
  );
}
