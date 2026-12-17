import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';

/// Kontrak sumber data rincian pesanan. Domain hanya bergantung pada ini.
abstract class RincianPesananRepository {
  /// Gagal dengan `kode == '404'` bila pesanan tidak ditemukan.
  Future<Hasil<Pesanan>> rincian(int id);

  /// Status pesanan terbaru dari server (sinkron Midtrans), null bila gagal.
  Future<String?> statusPesananTerbaru(String nomorPesanan);

  Future<Hasil<void>> ubahStatus(int id, String status);

  /// Sukses berisi data pesanan terbaru dari server (bisa null).
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int id, {
    required String alasan,
  });
}
