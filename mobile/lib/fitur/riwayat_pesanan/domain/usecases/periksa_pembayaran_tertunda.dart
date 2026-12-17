import '../../../../models/pesanan.dart';
import '../riwayat_pesanan_repository.dart';

/// Mengecek pesanan yang masih menunggu pembayaran (punya snap token).
/// Mengembalikan true begitu ditemukan satu yang statusnya sudah berubah.
class PeriksaPembayaranTertunda {
  final RiwayatPesananRepository _repo;
  const PeriksaPembayaranTertunda(this._repo);

  Future<bool> call(List<Pesanan> daftar) async {
    for (final p in daftar) {
      final token = p.snapToken;
      if (p.status.toLowerCase() != 'menunggu_pembayaran' ||
          token == null ||
          token.isEmpty) {
        continue;
      }
      try {
        final status = await _repo.statusPesananTerbaru(p.nomorPesanan);
        if (status != null && status != 'menunggu_pembayaran') return true;
      } catch (_) {
        // Pengecekan senyap: abaikan galat.
      }
    }
    return false;
  }
}
