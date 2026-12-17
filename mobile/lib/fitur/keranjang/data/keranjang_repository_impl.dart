import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../models/keranjang.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../domain/keranjang_repository.dart';

/// Implementasi memakai [LayananApi] (Dio, cache SQLite, antrean offline).
class KeranjangRepositoryImpl implements KeranjangRepository {
  const KeranjangRepositoryImpl();

  Hasil<void> _ringkas(ApiResponse r) =>
      r.berhasil ? Sukses<void>(null, tertunda: r.tertunda) : Gagal(r.message);

  @override
  Future<Hasil<DataKeranjang>> ambil() async {
    final r = await LayananApi.ambilKeranjang();
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(DataKeranjang.fromJson(r.data as Map<String, dynamic>));
    }
    return Gagal(r.message);
  }

  @override
  Future<Hasil<List<Produk>>> semuaProduk() async {
    final r = await LayananApi.ambilProduk();
    if (r.berhasil && r.data is List) {
      return Sukses(
        (r.data as List)
            .whereType<Map<String, dynamic>>()
            .map(Produk.fromJson)
            .toList(),
      );
    }
    return Gagal(r.message);
  }

  @override
  Future<Hasil<Produk>> rincianProduk(int id) async {
    final r = await LayananApi.ambilRincianProduk(id);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(Produk.fromJson(r.data as Map<String, dynamic>));
    }
    return Gagal(r.message);
  }

  @override
  Future<Hasil<void>> tambah({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async => _ringkas(
    await LayananApi.tambahKeKeranjang(
      produkId: produkId,
      varianId: varianId,
      jumlah: jumlah,
    ),
  );

  @override
  Future<Hasil<void>> ubahJumlah(int itemId, int jumlah) async =>
      _ringkas(await LayananApi.ubahJumlahKeranjang(itemId, jumlah));

  @override
  Future<Hasil<void>> ubahVarian(
    int itemId, {
    required int varianId,
    required int jumlah,
  }) async => _ringkas(
    await LayananApi.ubahItemKeranjang(
      itemId,
      varianId: varianId,
      jumlah: jumlah,
    ),
  );

  @override
  Future<Hasil<void>> hapus(int itemId) async =>
      _ringkas(await LayananApi.hapusDariKeranjang(itemId));
}
