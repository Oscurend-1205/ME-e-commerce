import '../../../../models/pesanan.dart';
import '../rincian_pesanan_repository.dart';

/// Untuk pesanan yang menunggu bayar dan punya snap token: cek status ke server.
/// True bila statusnya sudah berubah (perlu memuat ulang rincian).
class SinkronkanPembayaran {
  final RincianPesananRepository _repo;
  const SinkronkanPembayaran(this._repo);

  Future<bool> call(Pesanan p) async {
    final token = p.snapToken;
    if (p.status.toLowerCase() != 'menunggu_pembayaran' ||
        token == null ||
        token.isEmpty) {
      return false;
    }
    try {
      final status = await _repo.statusPesananTerbaru(p.nomorPesanan);
      return status != null && status != 'menunggu_pembayaran';
    } catch (_) {
      return false; // pengecekan senyap
    }
  }
}
