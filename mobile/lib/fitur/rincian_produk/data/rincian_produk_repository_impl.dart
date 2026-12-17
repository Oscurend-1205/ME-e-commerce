import '../../../core/hasil.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../domain/rincian_produk_repository.dart';

/// Implementasi memakai [LayananApi] (Dio + cache SQLite offline-first).
class RincianProdukRepositoryImpl implements RincianProdukRepository {
  const RincianProdukRepositoryImpl();

  @override
  Future<Hasil<Produk>> muat(int id) async {
    final r = await LayananApi.ambilRincianProduk(id);
    if (r.berhasil && r.data != null) {
      return Sukses(Produk.fromJson(r.data as Map<String, dynamic>));
    }
    return Gagal(r.message, kode: r.code);
  }
}
