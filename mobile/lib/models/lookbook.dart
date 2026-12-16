class LookbookItem {
  final int id;
  final String edisi;
  final String judul;
  final String subjudul;
  final String kutipan;
  final String cerita;
  final String gambarUtamaUrl;
  final List<String> galeriUrls;
  final int urutan;

  const LookbookItem({
    required this.id,
    required this.edisi,
    required this.judul,
    required this.subjudul,
    required this.kutipan,
    required this.cerita,
    required this.gambarUtamaUrl,
    required this.galeriUrls,
    this.urutan = 1,
  });

  factory LookbookItem.fromJson(Map<String, dynamic> json) {
    final galeriRaw = json['galeri_urls'];
    final galeri = galeriRaw is List
        ? galeriRaw.map((e) => e.toString()).where((u) => u.isNotEmpty).toList()
        : const <String>[];

    return LookbookItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      edisi: (json['edisi'] ?? 'EDISI 01 // 2026').toString(),
      judul: (json['judul'] ?? 'Lookbook ME').toString(),
      subjudul: (json['subjudul'] ?? '').toString(),
      kutipan: (json['kutipan'] ?? '').toString(),
      cerita: (json['cerita'] ?? '').toString(),
      gambarUtamaUrl: (json['gambar_utama_url'] ?? '').toString(),
      galeriUrls: galeri,
      urutan: (json['urutan'] as num?)?.toInt() ?? 1,
    );
  }
}
