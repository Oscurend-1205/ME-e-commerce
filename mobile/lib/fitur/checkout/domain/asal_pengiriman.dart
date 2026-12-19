/// Asal pengiriman barang: lokasi toko/gudang ME dari pengaturan admin.
/// Hanya kecamatan, kota, dan provinsi yang ditampilkan ke pelanggan
/// (alamat lengkap toko tidak dibuka).
class AsalPengiriman {
  final String kecamatan;
  final String kota;
  final String provinsi;

  const AsalPengiriman({
    this.kecamatan = '',
    this.kota = '',
    this.provinsi = '',
  });

  factory AsalPengiriman.dariJson(Map<dynamic, dynamic> json) =>
      AsalPengiriman(
        kecamatan: (json['nama_kecamatan'] ?? '').toString().trim(),
        kota: (json['nama_kota'] ?? '').toString().trim(),
        provinsi: (json['nama_provinsi'] ?? '').toString().trim(),
      );

  bool get kosong => kecamatan.isEmpty && kota.isEmpty && provinsi.isEmpty;

  /// "Gambir, Jakarta Pusat, DKI Jakarta" (huruf kapital semua → Title Case).
  String get label => [kecamatan, kota, provinsi]
      .where((e) => e.isNotEmpty)
      .map(_judul)
      .join(', ');

  static String _judul(String s) => s
      .toLowerCase()
      .split(' ')
      .map((k) => k.isEmpty ? k : k[0].toUpperCase() + k.substring(1))
      .join(' ');
}
