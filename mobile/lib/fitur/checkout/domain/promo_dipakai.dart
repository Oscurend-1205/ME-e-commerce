/// Kode promo yang sudah divalidasi server untuk item terpilih.
class PromoDipakai {
  final String kode;
  final String? deskripsi;
  final int diskon;

  const PromoDipakai({
    required this.kode,
    required this.diskon,
    this.deskripsi,
  });

  factory PromoDipakai.dariJson(Map<String, dynamic> json) => PromoDipakai(
    kode: (json['kode'] ?? '').toString(),
    deskripsi: json['deskripsi']?.toString(),
    diskon: (json['diskon'] as num?)?.toInt() ?? 0,
  );
}
