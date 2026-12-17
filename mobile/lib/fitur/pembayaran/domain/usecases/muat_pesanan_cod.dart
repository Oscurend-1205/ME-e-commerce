import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../pembayaran_repository.dart';

/// Muat pesanan untuk konfirmasi COD. Bila server gagal tetapi data awal dari
/// langkah sebelumnya tersedia, data awal itulah yang dipakai.
class MuatPesananCod {
  final PembayaranRepository _repo;
  const MuatPesananCod(this._repo);

  Future<Hasil<Pesanan>> call(
    int pesananId,
    Map<String, dynamic>? dataPesananAwal,
  ) async {
    final hasil = await _repo.rincianPesanan(pesananId);
    if (hasil is Sukses<Pesanan>) return hasil;
    if (dataPesananAwal != null) {
      return Sukses(Pesanan.fromJson(dataPesananAwal));
    }
    return hasil;
  }
}
