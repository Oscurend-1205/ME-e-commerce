import '../../../models/kurir.dart';

/// Hasil pengecekan ongkir ke kota tujuan.
class OpsiOngkir {
  /// Terurut dari tarif termurah.
  final List<Kurir> kurir;

  /// true bila tarif hanya estimasi jarak (RajaOngkir sedang tidak tersedia).
  final bool estimasiJarak;

  OpsiOngkir({required List<Kurir> kurir, required this.estimasiJarak})
    : kurir = List.unmodifiable(
        [...kurir]..sort((a, b) => a.tarif.compareTo(b.tarif)),
      );
}
