import '../../../core/hasil.dart';

/// Kontrak sumber data retur. Domain hanya bergantung pada ini.
abstract class ReturRepository {
  /// Sukses berisi pesan server. Gagal membawa `errors` validasi per kolom.
  Future<Hasil<String>> ajukan({
    required int pesananId,
    required String alasan,
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  });
}
