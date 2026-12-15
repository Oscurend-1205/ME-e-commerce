int _int(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;

DateTime? _waktu(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

/// Profil publik pengguna ME untuk fitur teman & chat.
class ProfilChat {
  final int id;
  final String kodeProfil;
  final String nama;
  final String? foto;

  /// Hanya terisi dari hasil pencarian: diri_sendiri | belum_berteman |
  /// menunggu_konfirmasi | meminta_pertemanan | teman
  final String? status;
  final int? permintaanId;

  /// Hanya terisi untuk anggota grup: admin | anggota
  final String? peran;

  const ProfilChat({
    required this.id,
    required this.kodeProfil,
    required this.nama,
    this.foto,
    this.status,
    this.permintaanId,
    this.peran,
  });

  String get inisial => nama.trim().isEmpty ? '?' : nama.trim()[0].toUpperCase();

  factory ProfilChat.fromJson(Map<String, dynamic> json) => ProfilChat(
    id: _int(json['id']),
    kodeProfil: (json['kode_profil'] ?? '').toString(),
    nama: (json['nama'] ?? 'Pengguna ME').toString(),
    foto: (json['foto']?.toString().isNotEmpty ?? false)
        ? json['foto'].toString()
        : null,
    status: json['status']?.toString(),
    permintaanId: json['permintaan_id'] == null ? null : _int(json['permintaan_id']),
    peran: json['peran']?.toString(),
  );
}

class PermintaanTeman {
  final int id;
  final ProfilChat pelanggan;
  final DateTime? dikirimPada;

  const PermintaanTeman({required this.id, required this.pelanggan, this.dikirimPada});

  factory PermintaanTeman.fromJson(Map<String, dynamic> json) => PermintaanTeman(
    id: _int(json['id']),
    pelanggan: ProfilChat.fromJson(Map<String, dynamic>.from(json['pelanggan'] as Map)),
    dikirimPada: _waktu(json['dikirim_pada']),
  );
}

class ProdukChat {
  final int id;
  final String nama;
  final int harga;
  final String kategori;
  final String merek;
  final String? gambarUrl;

  const ProdukChat({
    required this.id,
    required this.nama,
    required this.harga,
    required this.kategori,
    required this.merek,
    this.gambarUrl,
  });

  factory ProdukChat.fromJson(Map<String, dynamic> json) => ProdukChat(
    id: _int(json['id']),
    nama: (json['nama'] ?? 'Produk ME').toString(),
    harga: _int(json['harga']),
    kategori: (json['kategori'] ?? '').toString(),
    merek: (json['merek'] ?? 'ME').toString(),
    gambarUrl: json['gambar_url']?.toString(),
  );
}

class PesanChat {
  final int id;
  final int percakapanId;
  final String jenis;
  final String isi;
  final String? lampiranUrl;
  final String? namaLampiran;
  final int? ukuranLampiran;
  final int? produkId;
  final ProdukChat? produk;
  final bool milikSaya;
  final ProfilChat? pengirim;
  final DateTime? dibuatPada;

  /// true untuk pesan yang masih dikirim (tampil sementara di layar).
  final bool sedangDikirim;

  const PesanChat({
    required this.id,
    required this.percakapanId,
    required this.jenis,
    required this.isi,
    this.lampiranUrl,
    this.namaLampiran,
    this.ukuranLampiran,
    this.produkId,
    this.produk,
    required this.milikSaya,
    this.pengirim,
    this.dibuatPada,
    this.sedangDikirim = false,
  });

  bool get sistem => jenis == 'sistem';

  factory PesanChat.fromJson(Map<String, dynamic> json) => PesanChat(
    id: _int(json['id']),
    percakapanId: _int(json['percakapan_id']),
    jenis: (json['jenis'] ?? 'teks').toString(),
    isi: (json['isi'] ?? '').toString(),
    lampiranUrl: json['lampiran_url']?.toString(),
    namaLampiran: json['nama_lampiran']?.toString(),
    ukuranLampiran: json['ukuran_lampiran'] == null ? null : _int(json['ukuran_lampiran']),
    produkId: json['produk_id'] == null ? null : _int(json['produk_id']),
    produk: json['produk'] is Map
        ? ProdukChat.fromJson(Map<String, dynamic>.from(json['produk'] as Map))
        : null,
    milikSaya: json['milik_saya'] == true,
    pengirim: json['pengirim'] is Map
        ? ProfilChat.fromJson(Map<String, dynamic>.from(json['pengirim'] as Map))
        : null,
    dibuatPada: _waktu(json['dibuat_pada']),
  );
}

class PercakapanChat {
  final int id;
  final String tipe;
  final String nama;
  final String? foto;
  final ProfilChat? lawan;
  final int jumlahAnggota;
  final String? peranSaya;
  final int belumDibaca;
  final String? pesanTerakhir;
  final String? pengirimTerakhir;
  final bool pesanTerakhirMilikSaya;
  final DateTime? diperbaruiPada;
  final List<ProfilChat> anggota;

  const PercakapanChat({
    required this.id,
    required this.tipe,
    required this.nama,
    this.foto,
    this.lawan,
    this.jumlahAnggota = 2,
    this.peranSaya,
    this.belumDibaca = 0,
    this.pesanTerakhir,
    this.pengirimTerakhir,
    this.pesanTerakhirMilikSaya = false,
    this.diperbaruiPada,
    this.anggota = const [],
  });

  bool get grup => tipe == 'grup';
  bool get sayaAdmin => peranSaya == 'admin';
  String get inisial => nama.trim().isEmpty ? '?' : nama.trim()[0].toUpperCase();

  factory PercakapanChat.fromJson(Map<String, dynamic> json) {
    final terakhir = json['pesan_terakhir'] is Map
        ? Map<String, dynamic>.from(json['pesan_terakhir'] as Map)
        : null;
    return PercakapanChat(
      id: _int(json['id']),
      tipe: (json['tipe'] ?? 'pribadi').toString(),
      nama: (json['nama'] ?? 'Percakapan').toString(),
      foto: (json['foto']?.toString().isNotEmpty ?? false)
          ? json['foto'].toString()
          : null,
      lawan: json['lawan'] is Map
          ? ProfilChat.fromJson(Map<String, dynamic>.from(json['lawan'] as Map))
          : null,
      jumlahAnggota: _int(json['jumlah_anggota']),
      peranSaya: json['peran_saya']?.toString(),
      belumDibaca: _int(json['belum_dibaca']),
      pesanTerakhir: terakhir?['isi']?.toString(),
      pengirimTerakhir: terakhir?['pengirim_nama']?.toString(),
      pesanTerakhirMilikSaya: terakhir?['milik_saya'] == true,
      diperbaruiPada: _waktu(json['diperbarui_pada']),
      anggota: (json['anggota'] is List)
          ? (json['anggota'] as List)
              .whereType<Map>()
              .map((e) => ProfilChat.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}
