import '../../../../core/hasil.dart';
import '../../../../models/metode_pembayaran.dart';
import '../metode_pembayaran_repository.dart';

class MuatMetodePembayaran {
  final MetodePembayaranRepository _repo;
  const MuatMetodePembayaran(this._repo);

  Future<Hasil<List<MetodePembayaran>>> call() async {
    final hasil = await _repo.daftar();
    if (hasil case Gagal(:final pesan, :final kode)) {
      return Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal memuat metode pembayaran.',
        kode: kode,
      );
    }
    return hasil;
  }
}
