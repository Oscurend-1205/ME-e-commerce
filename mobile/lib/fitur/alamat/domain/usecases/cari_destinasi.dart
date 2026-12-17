import '../../../../core/hasil.dart';
import '../../../../models/lokasi.dart';
import '../lokasi_repository.dart';

/// Mencari destinasi RajaOngkir.
class CariDestinasi {
  final LokasiRepository _repo;
  const CariDestinasi(this._repo);

  static const panjangMinimum = 2;

  /// Kata kunci < 2 huruf tidak dicari.
  static bool layak(String kataKunci) =>
      kataKunci.trim().length >= panjangMinimum;

  Future<Hasil<List<DestinasiRajaOngkir>>> call(String kataKunci) =>
      _repo.cariDestinasi(kataKunci.trim());
}
