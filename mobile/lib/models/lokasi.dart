// Nilai hasil GPS, geocoding, dan pencocokan destinasi RajaOngkir.

class HasilLokasiGps {
  final bool berhasil;
  final double? latitude;
  final double? longitude;
  final String? pesanGalat;

  const HasilLokasiGps({
    required this.berhasil,
    this.latitude,
    this.longitude,
    this.pesanGalat,
  });
}

class HasilReverseGeocode {
  final String alamatJalan;
  final String kelurahan;
  final String kecamatan;
  final String kota;
  final String provinsi;
  final String kodePos;
  final String labelKotaLengkap;

  const HasilReverseGeocode({
    this.alamatJalan = '',
    this.kelurahan = '',
    this.kecamatan = '',
    this.kota = '',
    this.provinsi = '',
    this.kodePos = '',
    this.labelKotaLengkap = '',
  });
}

class DestinasiRajaOngkir {
  final String id;
  final String label;
  final String namaKota;
  final String kecamatan;
  final String kelurahan;
  final String provinsi;
  final String kodePos;

  const DestinasiRajaOngkir({
    required this.id,
    required this.label,
    required this.namaKota,
    this.kecamatan = '',
    this.kelurahan = '',
    this.provinsi = '',
    this.kodePos = '',
  });

  factory DestinasiRajaOngkir.fromJson(Map<String, dynamic> json) {
    return DestinasiRajaOngkir(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      namaKota: (json['nama'] ?? '').toString(),
      kecamatan: (json['kecamatan'] ?? '').toString(),
      kelurahan: (json['kelurahan'] ?? '').toString(),
      provinsi: (json['provinsi'] ?? '').toString(),
      kodePos: (json['kode_pos'] ?? '').toString(),
    );
  }
}

class HasilCocokanRajaOngkir {
  final DestinasiRajaOngkir destinasi;
  final bool apakahSekitar;

  const HasilCocokanRajaOngkir({
    required this.destinasi,
    this.apakahSekitar = false,
  });
}
