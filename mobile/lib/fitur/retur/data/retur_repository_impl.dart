import '../../../core/hasil.dart';
import '../../../services/layanan_api.dart';
import '../domain/retur_repository.dart';

/// Implementasi memakai [LayananApi].
class ReturRepositoryImpl implements ReturRepository {
  const ReturRepositoryImpl();

  @override
  Future<Hasil<String>> ajukan({
    required int pesananId,
    required String alasan,
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  }) async {
    final r = await LayananApi.ajukanRetur(
      pesananId: pesananId,
      alasan: alasan,
      keterangan: keterangan,
      namaBank: namaBank,
      nomorRekening: nomorRekening,
      namaPemilikRekening: namaPemilikRekening,
    );
    return r.berhasil
        ? Sukses(r.message)
        : Gagal(r.message, kode: r.code, errors: r.errors);
  }
}
