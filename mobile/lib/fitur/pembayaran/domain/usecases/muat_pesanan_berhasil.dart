import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../pembayaran_repository.dart';

/// Muat pesanan untuk halaman "pembayaran berhasil".
///
/// Status lunas hanya ditentukan server dari Midtrans. Bila masih
/// 'menunggu_pembayaran', server diminta mengecek ulang ke Midtrans lalu
/// pesanan dimuat ulang (aplikasi tidak pernah menandai 'dibayar' sendiri).
class MuatPesananBerhasil {
  final PembayaranRepository _repo;
  const MuatPesananBerhasil(this._repo);

  Future<Hasil<Pesanan>> call(int pesananId) async {
    final hasil = await _repo.rincianPesanan(pesananId);
    if (hasil is! Sukses<Pesanan>) return hasil;

    var pesanan = hasil.data;
    if (pesanan.status.toLowerCase() == 'menunggu_pembayaran') {
      try {
        await _repo.statusPesananTerbaru(pesanan.nomorPesanan);
        final ulang = await _repo.rincianPesanan(pesananId);
        if (ulang is Sukses<Pesanan>) pesanan = ulang.data;
      } catch (_) {}
    }
    return Sukses(pesanan);
  }
}
