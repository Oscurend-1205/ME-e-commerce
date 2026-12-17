import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../../../services/layanan_api.dart';
import '../domain/lacak_pengiriman_repository.dart';

/// Implementasi memakai [LayananApi] (Dio + cache SQLite).
class LacakPengirimanRepositoryImpl implements LacakPengirimanRepository {
  const LacakPengirimanRepositoryImpl();

  @override
  Future<Hasil<Pesanan>> rincian(int id) async {
    final r = await LayananApi.ambilRincianPesanan(id);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(Pesanan.fromJson(r.data as Map<String, dynamic>));
    }
    return Gagal(r.message, kode: r.code);
  }
}
