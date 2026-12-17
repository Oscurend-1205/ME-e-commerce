import '../../../../core/hasil.dart';
import '../../../../models/alamat.dart';
import '../checkout_repository.dart';
import '../opsi_ongkir.dart';

class CekOngkirTujuan {
  /// Berat rata-rata per barang (gram) untuk menghitung ongkir.
  static const int gramPerBarang = 500;

  final CheckoutRepository _repo;
  const CekOngkirTujuan(this._repo);

  /// Berat total: minimal satu barang.
  static int beratTotalGram(int jumlahBarang) =>
      (jumlahBarang > 0 ? jumlahBarang : 1) * gramPerBarang;

  /// Gagal bila alamat belum punya kota tujuan atau server menolak.
  Future<Hasil<OpsiOngkir>> call({
    required Alamat alamat,
    required int jumlahBarang,
    required int fallbackKurirId,
  }) {
    final kotaId = alamat.kotaId;
    if (kotaId == null || kotaId.isEmpty) {
      return Future.value(const Gagal('Alamat belum memiliki kota tujuan.'));
    }
    return _repo.opsiOngkir(
      kotaId: kotaId,
      beratGram: beratTotalGram(jumlahBarang),
      namaTujuan: [
        alamat.kotaNama,
        alamat.provinsiNama,
      ].whereType<String>().where((e) => e.trim().isNotEmpty).join(', '),
      latitude: alamat.latitude,
      longitude: alamat.longitude,
      fallbackKurirId: fallbackKurirId,
    );
  }
}
