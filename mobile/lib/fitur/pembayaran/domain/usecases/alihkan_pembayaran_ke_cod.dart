import '../../../../core/hasil.dart';
import '../aturan_midtrans.dart';
import '../pembayaran_repository.dart';

/// Alihkan pesanan dari halaman Midtrans Snap ke COD dengan alasan pengguna.
class AlihkanPembayaranKeCod {
  final PembayaranRepository _repo;
  const AlihkanPembayaranKeCod(this._repo);

  Future<Hasil<Map<String, dynamic>?>> call(int pesananId, String? alasan) {
    return _repo.alihkanKeCod(
      pesananId,
      alasan: alasan ?? AturanMidtrans.alasanCodBawaan,
    );
  }
}
