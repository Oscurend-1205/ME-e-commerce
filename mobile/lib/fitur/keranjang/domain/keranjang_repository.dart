import '../../../core/hasil.dart';
import '../../../models/keranjang.dart';
import '../../../models/produk.dart';

/// Kontrak sumber data tas belanja. Domain hanya bergantung pada ini.
abstract class KeranjangRepository {
  Future<Hasil<DataKeranjang>> ambil();

  /// Seluruh produk katalog (dasar rekomendasi).
  Future<Hasil<List<Produk>>> semuaProduk();

  /// Rincian produk lengkap dengan varian.
  Future<Hasil<Produk>> rincianProduk(int id);

  Future<Hasil<void>> tambah({
    required int produkId,
    required int varianId,
    required int jumlah,
  });

  Future<Hasil<void>> ubahJumlah(int itemId, int jumlah);

  Future<Hasil<void>> ubahVarian(
    int itemId, {
    required int varianId,
    required int jumlah,
  });

  Future<Hasil<void>> hapus(int itemId);
}
