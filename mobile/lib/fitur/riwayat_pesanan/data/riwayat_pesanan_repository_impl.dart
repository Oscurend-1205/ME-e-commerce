import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../../../services/layanan_api.dart';
import '../domain/riwayat_pesanan_repository.dart';

/// Implementasi memakai [LayananApi] (Dio, cache SQLite, antrean offline).
class RiwayatPesananRepositoryImpl implements RiwayatPesananRepository {
  const RiwayatPesananRepositoryImpl();

  @override
  Future<Hasil<List<Pesanan>>> daftar() async {
    final r = await LayananApi.ambilRiwayatPesanan();
    if (r.berhasil && r.data is List) {
      return Sukses(
        (r.data as List)
            .map((p) => Pesanan.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
    }
    return Gagal(r.message);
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
  Future<Hasil<void>> tambahKeKeranjang({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    final r = await LayananApi.tambahKeKeranjang(
      produkId: produkId,
      varianId: varianId,
      jumlah: jumlah,
    );
    return r.berhasil
        ? Sukses<void>(null, tertunda: r.tertunda)
        : Gagal(r.message);
  }
}
