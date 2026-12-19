/// Model alamat penerima — dipakai Buku Alamat (Akun) dan Checkout.
/// Menyimpan detail alamat serta koordinat peta Leaflet dan ID destinasi RajaOngkir.
class Alamat {
  final String id;

  /// ID baris `alamat_pelanggan` di server. Null = alamat belum tersimpan di server
  /// (data lama dari penyimpanan lokal, atau alamat sekali pakai saat checkout).
  final int? serverId;
  final String nama;
  final String telepon;
  final String alamat;
  final String label;
  final String catatan;
  final bool utama;
  final String? kotaId;
  final String? kotaNama;
  final String? desa;
  final String? kecamatan;
  final String? provinsiNama;
  final String? kodePos;
  final double? latitude;
  final double? longitude;

  const Alamat({
    required this.id,
    this.serverId,
    required this.nama,
    required this.telepon,
    required this.alamat,
    required this.label,
    this.catatan = '',
    this.utama = false,
    this.kotaId,
    this.kotaNama,
    this.desa,
    this.kecamatan,
    this.provinsiNama,
    this.kodePos,
    this.latitude,
    this.longitude,
  });

  bool get tersimpanDiServer => serverId != null;

  Alamat copyWith({
    String? id,
    int? serverId,
    String? nama,
    String? telepon,
    String? alamat,
    String? label,
    String? catatan,
    bool? utama,
    String? kotaId,
    String? kotaNama,
    String? desa,
    String? kecamatan,
    String? provinsiNama,
    String? kodePos,
    double? latitude,
    double? longitude,
  }) {
    return Alamat(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      nama: nama ?? this.nama,
      telepon: telepon ?? this.telepon,
      alamat: alamat ?? this.alamat,
      label: label ?? this.label,
      catatan: catatan ?? this.catatan,
      utama: utama ?? this.utama,
      kotaId: kotaId ?? this.kotaId,
      kotaNama: kotaNama ?? this.kotaNama,
      desa: desa ?? this.desa,
      kecamatan: kecamatan ?? this.kecamatan,
      provinsiNama: provinsiNama ?? this.provinsiNama,
      kodePos: kodePos ?? this.kodePos,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  /// Format cache lokal (SharedPreferences).
  Map<String, dynamic> toJson() => {
    'id': id,
    'serverId': serverId,
    'nama': nama,
    'telepon': telepon,
    'alamat': alamat,
    'label': label,
    'catatan': catatan,
    'utama': utama,
    'kotaId': kotaId,
    'kotaNama': kotaNama,
    'desa': desa,
    'kecamatan': kecamatan,
    'provinsiNama': provinsiNama,
    'kodePos': kodePos,
    'latitude': latitude,
    'longitude': longitude,
  };

  /// Body untuk POST/PUT /api/alamat.
  Map<String, dynamic> toServerJson() => {
    'label': label,
    'nama_penerima': nama,
    'telepon': telepon,
    'alamat': alamat,
    'catatan': catatan,
    'kota_id': kotaId,
    'kota_nama': kotaNama,
    'desa': desa,
    'kecamatan': kecamatan,
    'provinsi_nama': provinsiNama,
    'kode_pos': kodePos,
    'latitude': latitude,
    'longitude': longitude,
    'utama': utama,
  };

  /// Membaca format cache lokal maupun format server (`nama_penerima`, `kota_id`, ...).
  factory Alamat.fromJson(Map<String, dynamic> json) {
    final dariServer = json.containsKey('nama_penerima');
    if (dariServer) {
      final sid = json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '');
      return Alamat(
        id: 'srv-${sid ?? 0}',
        serverId: sid,
        nama: (json['nama_penerima'] ?? '').toString(),
        telepon: (json['telepon'] ?? '').toString(),
        alamat: (json['alamat'] ?? '').toString(),
        label: (json['label'] ?? 'Alamat').toString(),
        catatan: (json['catatan'] ?? '').toString(),
        utama: json['utama'] == true || json['utama'] == 1,
        kotaId: json['kota_id']?.toString(),
        kotaNama: json['kota_nama']?.toString(),
        desa: json['desa']?.toString(),
        kecamatan: json['kecamatan']?.toString(),
        provinsiNama: json['provinsi_nama']?.toString(),
        kodePos: json['kode_pos']?.toString(),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );
    }

    return Alamat(
      id: (json['id'] ?? '').toString(),
      serverId: json['serverId'] is int ? json['serverId'] as int : null,
      nama: (json['nama'] ?? '').toString(),
      telepon: (json['telepon'] ?? '').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      label: (json['label'] ?? 'Alamat').toString(),
      catatan: (json['catatan'] ?? '').toString(),
      utama: json['utama'] == true,
      kotaId: json['kotaId']?.toString(),
      kotaNama: json['kotaNama']?.toString(),
      desa: json['desa']?.toString(),
      kecamatan: json['kecamatan']?.toString(),
      provinsiNama: json['provinsiNama']?.toString(),
      kodePos: json['kodePos']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}
