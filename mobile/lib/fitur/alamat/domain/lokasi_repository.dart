import '../../../core/hasil.dart';
import '../../../models/lokasi.dart';

/// Kontrak layanan lokasi: GPS, geocoding, dan destinasi RajaOngkir.
abstract class LokasiRepository {
  Future<HasilLokasiGps> lokasiSaatIni();

  Future<HasilReverseGeocode?> reverseGeocode(double lat, double lng);

  Future<HasilCocokanRajaOngkir?> cocokanDestinasi({
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  });

  Future<({double lat, double lng})?> geocodeAlamat(String kueri);

  Future<Hasil<List<DestinasiRajaOngkir>>> cariDestinasi(String kataKunci);
}
