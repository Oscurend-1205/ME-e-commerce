import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';

/// Kontrak sumber data riwayat pesanan. Domain hanya bergantung pada ini.
abstract class RiwayatPesananRepository {
  Future<Hasil<List<Pesanan>>> daftar();

  /// Status pesanan terbaru dari server, atau null bila gagal dicek.
  Future<String?> statusPesananTerbaru(String nomorPesanan);

  Future<Hasil<void>> tambahKeKeranjang({
    required int produkId,
    required int varianId,
    required int jumlah,
  });
}
