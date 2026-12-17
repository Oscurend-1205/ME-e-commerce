import '../../../../core/hasil.dart';
import '../../../../models/keranjang.dart';
import '../../../../models/produk.dart';
import '../keranjang_repository.dart';

/// Isi tas beserta produk rekomendasi (cross-sell).
class IsiTas {
  final DataKeranjang data;
  final List<Produk> rekomendasi;
  const IsiTas(this.data, this.rekomendasi);
}

class MuatKeranjang {
  static const int maksRekomendasi = 6;
  final KeranjangRepository _repo;
  const MuatKeranjang(this._repo);

  Future<Hasil<IsiTas>> call() async {
    final hasil = await Future.wait([_repo.ambil(), _repo.semuaProduk()]);
    final keranjang = hasil[0] as Hasil<DataKeranjang>;
    final produk = hasil[1] as Hasil<List<Produk>>;

    if (keranjang is! Sukses<DataKeranjang>) {
      return Gagal((keranjang as Gagal<DataKeranjang>).pesan);
    }

    final data = keranjang.data;
    final idDiTas = data.items.map((i) => i.produkId).toSet();
    final rekomendasi = produk is Sukses<List<Produk>>
        ? produk.data
              .where((p) => !idDiTas.contains(p.id))
              .take(maksRekomendasi)
              .toList()
        : <Produk>[];
    return Sukses(IsiTas(data, rekomendasi));
  }
}
