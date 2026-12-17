import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';

/// Kontrak sumber data lacak pengiriman. Domain hanya bergantung pada ini.
abstract class LacakPengirimanRepository {
  /// Rincian pesanan terbaru (posisi kurir, resi, rute).
  Future<Hasil<Pesanan>> rincian(int id);
}
