import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../../../services/layanan_api.dart';
import '../domain/rincian_pesanan_repository.dart';

/// Implementasi memakai [LayananApi] (Dio, cache SQLite, antrean offline).
class RincianPesananRepositoryImpl implements RincianPesananRepository {
  const RincianPesananRepositoryImpl();

  @override
  Future<Hasil<Pesanan>> rincian(int id) async {
    final r = await LayananApi.ambilRincianPesanan(id);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(Pesanan.fromJson(r.data as Map<String, dynamic>));
    }
    return Gagal(r.message, kode: r.code);
  }

  @override
  Future<String?> statusPesananTerbaru(String nomorPesanan) async {
    final r = await LayananApi.cekStatusPembayaran(nomorPesanan);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return (r.data as Map<String, dynamic>)['status_pesanan'] as String?;
    }
    return null;
  }

  @override
  Future<Hasil<void>> ubahStatus(int id, String status) async {
    final r = await LayananApi.ubahStatusPesanan(id, status);
    return r.berhasil
        ? Sukses<void>(null, tertunda: r.tertunda)
        : Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int id, {
    required String alasan,
  }) async {
    try {
      final r = await LayananApi.fallbackCod(pesananId: id, alasan: alasan);
      if (!r.berhasil) return Gagal(r.message, kode: r.code);
      return Sukses(
        r.data is Map<String, dynamic> ? r.data as Map<String, dynamic> : null,
      );
    } catch (e) {
      return Gagal('Gagal mengganti ke COD: $e');
    }
  }
}
