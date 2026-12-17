import '../pembayaran_repository.dart';

/// Minta server mengecek status pembayaran ke Midtrans lalu mengembalikan
/// status pesanan terbaru (null bila server tidak memberi data).
class CekStatusPembayaran {
  final PembayaranRepository _repo;
  const CekStatusPembayaran(this._repo);

  Future<String?> call(String nomorPesanan) =>
      _repo.statusPesananTerbaru(nomorPesanan);
}
