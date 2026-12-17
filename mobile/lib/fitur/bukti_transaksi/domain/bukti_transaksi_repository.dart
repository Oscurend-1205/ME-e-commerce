import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';

/// Kontrak sumber data bukti transaksi. Domain hanya bergantung pada ini,
/// bukan pada Dio/API, sehingga mudah diganti atau dipalsukan di tes.
abstract class BuktiTransaksiRepository {
  /// Rincian lengkap satu pesanan (termasuk item).
  Future<Hasil<Pesanan>> rincianPesanan(int id);

  /// Seluruh pesanan milik pelanggan yang sedang masuk.
  Future<Hasil<List<Pesanan>>> semuaPesanan();
}
