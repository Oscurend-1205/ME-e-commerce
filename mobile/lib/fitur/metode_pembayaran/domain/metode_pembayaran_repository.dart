import '../../../core/hasil.dart';
import '../../../models/metode_pembayaran.dart';

/// Kontrak sumber data metode pembayaran. Domain hanya bergantung pada ini.
abstract class MetodePembayaranRepository {
  Future<Hasil<List<MetodePembayaran>>> daftar();
}
