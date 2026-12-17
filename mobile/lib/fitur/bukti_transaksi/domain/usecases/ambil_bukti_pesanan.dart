import '../../../../core/hasil.dart';
import '../../../../models/pesanan.dart';
import '../bukti_transaksi_repository.dart';

/// Ambil rincian lengkap satu pesanan. Bila gagal, data awal tetap dipakai
/// agar bukti masih bisa ditampilkan.
class AmbilBuktiPesanan {
  final BuktiTransaksiRepository _repo;
  const AmbilBuktiPesanan(this._repo);

  Future<Pesanan> call(Pesanan awal) async {
    final hasil = await _repo.rincianPesanan(awal.id);
    return switch (hasil) {
      Sukses(:final data) => data,
      Gagal() => awal,
    };
  }
}
