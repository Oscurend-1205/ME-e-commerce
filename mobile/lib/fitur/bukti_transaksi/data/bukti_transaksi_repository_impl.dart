import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../../../services/layanan_api.dart';
import '../domain/bukti_transaksi_repository.dart';

/// Implementasi repositori yang memakai [LayananApi] (Dio + cache offline).
class BuktiTransaksiRepositoryImpl implements BuktiTransaksiRepository {
  const BuktiTransaksiRepositoryImpl();

  @override
  Future<Hasil<Pesanan>> rincianPesanan(int id) async {
    final respon = await LayananApi.ambilRincianPesanan(id);
    if (respon.berhasil && respon.data is Map<String, dynamic>) {
      return Sukses(Pesanan.fromJson(respon.data as Map<String, dynamic>));
    }
    return Gagal(respon.message);
  }

  @override
  Future<Hasil<List<Pesanan>>> semuaPesanan() async {
    final respon = await LayananApi.ambilRiwayatPesanan();
    if (respon.berhasil && respon.data is List) {
      return Sukses(
        (respon.data as List)
            .whereType<Map<String, dynamic>>()
            .map(Pesanan.fromJson)
            .toList(),
      );
    }
    return Gagal(respon.message);
  }
}
