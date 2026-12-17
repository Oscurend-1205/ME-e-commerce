import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../aturan_beranda.dart';
import '../beranda_repository.dart';

class MuatProdukBaru {
  final BerandaRepository _repo;
  const MuatProdukBaru(this._repo);

  /// Produk terbaru dari cache; null bila cache belum ada atau kosong.
  List<Produk>? tersimpan() {
    final cache = _repo.produkTersimpan;
    if (cache != null && cache.isNotEmpty) {
      return AturanBeranda.urutkanTerbaru(cache);
    }
    return null;
  }

  Future<Hasil<List<Produk>>> call({bool paksa = false}) async {
    final hasil = await _repo.muatProduk(paksa: paksa);
    return switch (hasil) {
      Sukses(data: final d) => Sukses(AturanBeranda.urutkanTerbaru(d)),
      Gagal(:final pesan, :final kode) => Gagal(pesan, kode: kode),
    };
  }
}
