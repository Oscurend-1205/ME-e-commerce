import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../bukti_transaksi_repository.dart';

/// Daftar pesanan yang berhak punya bukti transaksi.
class AmbilDaftarBukti {
  final BuktiTransaksiRepository _repo;
  const AmbilDaftarBukti(this._repo);

  Future<Hasil<List<Pesanan>>> call() async {
    final hasil = await _repo.semuaPesanan();
    return switch (hasil) {
      Sukses(:final data) => Sukses(data.where(punyaBukti).toList()),
      Gagal(:final pesan) => Gagal(pesan),
    };
  }

  /// Aturan bisnis: bukti hanya untuk pesanan yang sudah dibayar, diproses,
  /// dikirim, atau selesai.
  static bool punyaBukti(Pesanan p) => const {
    'dibayar',
    'diproses',
    'dikirim',
    'selesai',
  }.contains(p.status.toLowerCase());
}
