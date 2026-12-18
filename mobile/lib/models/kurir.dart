class Kurir {
  final int id;
  final String nama;
  final String wilayah;
  final int tarif;
  final String? kode;
  final String? service;
  final String? estimasi;
  final bool isRajaOngkir;

  Kurir({
    required this.id,
    required this.nama,
    required this.wilayah,
    required this.tarif,
    this.kode,
    this.service,
    this.estimasi,
    this.isRajaOngkir = false,
  });

  factory Kurir.fromJson(Map<String, dynamic> json) {
    return Kurir(
      id: json['id'] ?? 0,
      nama: json['nama'] ?? '',
      wilayah: json['wilayah'] ?? '',
      tarif: json['tarif'] ?? 0,
      kode: json['kode'] as String?,
      service: json['service'] as String?,
      estimasi: json['estimasi'] as String?,
      isRajaOngkir: json['is_rajaongkir'] == true,
    );
  }

  /// Buat model Kurir dari hasil endpoint RajaOngkir (/api/ongkir)
  /// dengan [fallbackKurirId] sebagai ID kurir database untuk foreign key checkout.
  factory Kurir.dariRajaOngkir(
    Map<String, dynamic> json, {
    required int fallbackKurirId,
  }) {
    final namaKurir = (json['nama'] ?? '').toString();
    final service = (json['service'] ?? '').toString();
    final deskripsi = (json['deskripsi'] ?? '').toString();
    final estimasi = (json['estimasi'] ?? '').toString();
    final labelService = service.isNotEmpty
        ? '$namaKurir ($service)'
        : namaKurir;
    final infoWilayah = [
      if (deskripsi.isNotEmpty) deskripsi,
      if (estimasi.isNotEmpty) 'Est. $estimasi',
    ].join(' • ');

    return Kurir(
      id: fallbackKurirId,
      nama: labelService,
      wilayah: infoWilayah.isNotEmpty ? infoWilayah : 'RajaOngkir Real-Time',
      tarif: json['tarif'] is int
          ? json['tarif'] as int
          : int.tryParse(json['tarif'].toString()) ?? 0,
      kode: (json['kode'] ?? '').toString(),
      service: service,
      estimasi: estimasi,
      isRajaOngkir: true,
    );
  }
}
