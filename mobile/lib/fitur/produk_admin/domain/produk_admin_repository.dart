import '../../../core/hasil.dart';
import '../../../models/produk.dart';

/// Kontrak sumber data produk untuk admin. Domain hanya bergantung pada ini.
abstract class ProdukAdminRepository {
  /// Gagal membawa `kode` galat server (untuk menentukan jenis galat layar).
  Future<Hasil<List<Produk>>> daftar();

  Future<Hasil<void>> hapus(int id);

  /// [id] null = tambah produk baru, selain itu = ubah produk tersebut.
  /// Gagal membawa `errors` validasi per kolom bila server mengirimnya.
  Future<Hasil<void>> simpan(int? id, Map<String, dynamic> payload);
}
