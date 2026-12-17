import '../../../../models/lokasi.dart';
import '../lokasi_repository.dart';

/// Hasil menerjemahkan sebuah titik peta menjadi wilayah.
sealed class WilayahTitik {
  const WilayahTitik();
}

/// Cocok dengan destinasi RajaOngkir ([sekitar] = hanya area terdekat).
class WilayahCocok extends WilayahTitik {
  final HasilReverseGeocode geo;
  final DestinasiRajaOngkir destinasi;
  final bool sekitar;
  const WilayahCocok(this.geo, this.destinasi, {required this.sekitar});
}

/// Alamat terdeteksi tetapi belum cocok dengan RajaOngkir (pilih manual).
class WilayahTerdeteksi extends WilayahTitik {
  final HasilReverseGeocode geo;
  const WilayahTerdeteksi(this.geo);
}

/// Reverse geocoding gagal; hanya koordinat yang diketahui.
class WilayahTakDikenal extends WilayahTitik {
  const WilayahTakDikenal();
}

/// Reverse geocode titik peta lalu cocokkan dengan destinasi RajaOngkir.
class TentukanWilayahTitik {
  final LokasiRepository _repo;
  const TentukanWilayahTitik(this._repo);

  Future<WilayahTitik> call(double lat, double lng) async {
    final geo = await _repo.reverseGeocode(lat, lng);
    if (geo == null) return const WilayahTakDikenal();

    final cocokan = await _repo.cocokanDestinasi(
      kodePos: geo.kodePos,
      kelurahan: geo.kelurahan,
      kecamatan: geo.kecamatan,
      kota: geo.kota,
      provinsi: geo.provinsi,
    );
    if (cocokan == null) return WilayahTerdeteksi(geo);
    return WilayahCocok(geo, cocokan.destinasi, sekitar: cocokan.apakahSekitar);
  }
}
