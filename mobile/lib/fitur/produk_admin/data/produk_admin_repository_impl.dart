import '../../../core/hasil.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../domain/produk_admin_repository.dart';

/// Implementasi memakai [LayananApi].
class ProdukAdminRepositoryImpl implements ProdukAdminRepository {
  const ProdukAdminRepositoryImpl();

  @override
  Future<Hasil<List<Produk>>> daftar() async {
    final r = await LayananApi.ambilProduk();
    if (r.berhasil && r.data is List) {
      return Sukses(
        (r.data as List)
            .map((p) => Produk.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
    }
    return Gagal(r.message, kode: r.code, errors: r.errors);
  }

  @override
  Future<Hasil<void>> hapus(int id) async {
    final r = await LayananApi.hapusProduk(id);
    return r.berhasil
        ? const Sukses<void>(null)
        : Gagal(r.message, kode: r.code, errors: r.errors);
  }

  @override
  Future<Hasil<void>> simpan(int? id, Map<String, dynamic> payload) async {
    final r = id != null
        ? await LayananApi.ubahProduk(id, payload)
        : await LayananApi.tambahProduk(payload);
    return r.berhasil
        ? const Sukses<void>(null)
        : Gagal(r.message, kode: r.code, errors: r.errors);
  }
}
