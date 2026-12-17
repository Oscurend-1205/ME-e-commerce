import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../models/chat.dart';
import '../../../services/layanan_api.dart';
import '../domain/notifikasi_repository.dart';

/// Implementasi memakai [LayananApi] (endpoint teman).
class NotifikasiRepositoryImpl implements NotifikasiRepository {
  const NotifikasiRepositoryImpl();

  @override
  Future<Hasil<List<PermintaanTeman>>> permintaanMasuk() async {
    final respon = await LayananApi.ambilPermintaanTeman();
    if (respon.berhasil && respon.data is Map) {
      final d = Map<String, dynamic>.from(respon.data as Map);
      final daftar = (d['masuk'] is List ? (d['masuk'] as List) : const [])
          .whereType<Map>()
          .map((e) => PermintaanTeman.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return Sukses(daftar);
    }
    return Gagal(respon.message, kode: respon.code);
  }

  @override
  Future<Hasil<String>> terima(int permintaanId) async =>
      _pesan(await LayananApi.terimaPermintaanTeman(permintaanId));

  @override
  Future<Hasil<String>> tolak(int permintaanId) async =>
      _pesan(await LayananApi.tolakPermintaanTeman(permintaanId));

  Hasil<String> _pesan(ApiResponse r) => r.berhasil
      ? Sukses(r.message)
      : Gagal(r.message, kode: r.code);
}
