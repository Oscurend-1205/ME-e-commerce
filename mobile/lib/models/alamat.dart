/// Model alamat penerima untuk alur checkout.
/// Menyimpan detail alamat serta koordinat peta Leaflet dan ID destinasi RajaOngkir.
class Alamat {
  final String id;
  final String nama;
  final String telepon;
  final String alamat;
  final String label;
  final String catatan;
  final bool utama;
  final String? kotaId;
  final String? kotaNama;
  final String? provinsiNama;
  final String? kodePos;
  final double? latitude;
  final double? longitude;

  const Alamat({
    required this.id,
    required this.nama,
    required this.telepon,
    required this.alamat,
    required this.label,
    this.catatan = '',
    this.utama = false,
    this.kotaId,
    this.kotaNama,
    this.provinsiNama,
    this.kodePos,
    this.latitude,
    this.longitude,
  });

  Alamat copyWith({
    String? id,
    String? nama,
    String? telepon,
    String? alamat,
    String? label,
    String? catatan,
    bool? utama,
    String? kotaId,
    String? kotaNama,
    String? provinsiNama,
    String? kodePos,
    double? latitude,
    double? longitude,
  }) {
    return Alamat(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      telepon: telepon ?? this.telepon,
      alamat: alamat ?? this.alamat,
      label: label ?? this.label,
      catatan: catatan ?? this.catatan,
      utama: utama ?? this.utama,
      kotaId: kotaId ?? this.kotaId,
      kotaNama: kotaNama ?? this.kotaNama,
      provinsiNama: provinsiNama ?? this.provinsiNama,
      kodePos: kodePos ?? this.kodePos,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'telepon': telepon,
    'alamat': alamat,
    'label': label,
    'catatan': catatan,
    'utama': utama,
    'kotaId': kotaId,
    'kotaNama': kotaNama,
    'provinsiNama': provinsiNama,
    'kodePos': kodePos,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory Alamat.fromJson(Map<String, dynamic> json) => Alamat(
    id: (json['id'] ?? '').toString(),
    nama: (json['nama'] ?? '').toString(),
    telepon: (json['telepon'] ?? '').toString(),
    alamat: (json['alamat'] ?? '').toString(),
    label: (json['label'] ?? 'Alamat').toString(),
    catatan: (json['catatan'] ?? '').toString(),
    utama: json['utama'] == true,
    kotaId: json['kotaId']?.toString(),
    kotaNama: json['kotaNama']?.toString(),
    provinsiNama: json['provinsiNama']?.toString(),
    kodePos: json['kodePos']?.toString(),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}
