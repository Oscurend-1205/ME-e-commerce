import '../../../core/hasil.dart';
import '../../../models/produk.dart';

/// Kontrak sumber data rincian produk. Domain hanya bergantung pada ini.
abstract class RincianProdukRepository {
  /// Muat produk lengkap dengan varian. `Gagal.kode` membawa kode server
  /// (mis. `404` untuk produk yang sudah dihapus).
  Future<Hasil<Produk>> muat(int id);
}
