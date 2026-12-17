import '../../../core/hasil.dart';
import '../../../models/metode_pembayaran.dart';
import '../../../services/layanan_api.dart';
import '../domain/metode_pembayaran_repository.dart';

/// Implementasi memakai [LayananApi] (cache offline di lapisan API).
class MetodePembayaranRepositoryImpl implements MetodePembayaranRepository {
  const MetodePembayaranRepositoryImpl();

  @override
  Future<Hasil<List<MetodePembayaran>>> daftar() async {
    final r = await LayananApi.ambilMetodePembayaran();
    if (r.berhasil && r.data is List) {
      return Sukses(
        (r.data as List)
            .whereType<Map>()
            .map((e) => MetodePembayaran.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    }
    return Gagal(r.message, kode: r.code);
  }
}
