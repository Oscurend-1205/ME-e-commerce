import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';

/// Kontrak sumber data layar pembayaran (Midtrans Snap, QRIS, berhasil, COD).
/// Domain hanya bergantung pada ini.
abstract class PembayaranRepository {
  /// Rincian pesanan. Gagal dengan `kode == '404'` bila tidak ditemukan.
  Future<Hasil<Pesanan>> rincianPesanan(int id);

  /// Status pesanan terbaru dari server (sinkron Midtrans).
  ///
  /// null bila server tidak memberi data; string kosong bila data ada tetapi
  /// tanpa `status_pesanan`. Galat tak terduga dilempar ke pemanggil.
  Future<String?> statusPesananTerbaru(String nomorPesanan);

  Future<Hasil<void>> ubahStatus(int id, String status);

  /// Alihkan pesanan online yang gagal menjadi COD. Sukses berisi data
  /// pesanan terbaru dari server (bisa null).
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int id, {
    required String alasan,
  });
}
