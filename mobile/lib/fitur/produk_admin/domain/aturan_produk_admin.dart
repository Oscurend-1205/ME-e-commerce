/// Satu baris varian pada form produk (nilai mentah teks).
class VarianInput {
  final int? id;
  final String ukuran;
  final String warna;
  final String stok;

  const VarianInput({
    this.id,
    required this.ukuran,
    required this.warna,
    required this.stok,
  });
}

/// Isi form produk (nilai mentah teks) sebelum divalidasi/dikirim.
class FormProdukInput {
  final String nama;
  final String harga;
  final String kategori;
  final String bahan;
  final String merek;
  final String deskripsi;
  final String gambar;
  final bool tersedia;
  final List<VarianInput> varian;

  const FormProdukInput({
    required this.nama,
    required this.harga,
    required this.kategori,
    required this.bahan,
    required this.merek,
    required this.deskripsi,
    required this.gambar,
    required this.tersedia,
    required this.varian,
  });
}

/// Aturan murni form produk admin (tanpa Flutter).
class AturanProdukAdmin {
  AturanProdukAdmin._();

  static const pesanVarianKosong = 'Minimal satu varian produk wajib diisi.';
  static const pesanVarianTidakLengkap =
      'Lengkapi ukuran, warna, dan stok setiap varian.';

  static String? wajib(String? nilai) =>
      (nilai == null || nilai.trim().isEmpty) ? 'Wajib diisi.' : null;

  static String? angkaPositif(String? nilai) {
    final n = int.tryParse((nilai ?? '').trim());
    if (n == null || n < 1) return 'Harga harus bilangan bulat lebih dari 0.';
    return null;
  }

  static String? stokValid(String? nilai) {
    final n = int.tryParse((nilai ?? '').trim());
    if (n == null || n < 0) return 'Stok harus bilangan bulat minimal 0.';
    return null;
  }

  /// Pesan galat bila daftar varian tidak layak dikirim, null bila layak.
  static String? periksaVarian(List<VarianInput> varian) {
    if (varian.isEmpty) return pesanVarianKosong;
    for (final v in varian) {
      if (v.ukuran.trim().isEmpty ||
          v.warna.trim().isEmpty ||
          int.tryParse(v.stok.trim()) == null) {
        return pesanVarianTidakLengkap;
      }
    }
    return null;
  }

  /// Muatan JSON untuk API. Form harus sudah lolos validasi.
  static Map<String, dynamic> bangunPayload(FormProdukInput f) {
    final deskripsi = f.deskripsi.trim();
    final gambar = f.gambar.trim();
    return <String, dynamic>{
      'nama': f.nama.trim(),
      'harga': int.parse(f.harga.trim()),
      'kategori': f.kategori.trim(),
      'bahan': f.bahan.trim(),
      'merek': f.merek.trim(),
      'deskripsi': deskripsi.isEmpty ? null : deskripsi,
      'tersedia': f.tersedia,
      if (gambar.isNotEmpty) 'gambar': gambar,
      'varian': f.varian
          .map(
            (v) => {
              if (v.id != null) 'id': v.id,
              'ukuran': v.ukuran.trim(),
              'warna': v.warna.trim(),
              'stok': int.parse(v.stok.trim()),
            },
          )
          .toList(),
    };
  }

  /// Daftar pesan galat untuk dialog "Gagal Menyimpan": satu baris per kolom
  /// galat server, atau [pesan] bila tidak ada galat per kolom.
  static List<String> pesanGalat(String pesan, Map<String, dynamic>? errors) {
    final daftar = <String>[];
    if (errors != null && errors.isNotEmpty) {
      for (final entry in errors.entries) {
        final nilai = entry.value;
        final teks = nilai is List ? nilai.join(', ') : nilai.toString();
        daftar.add('${entry.key}: $teks');
      }
    }
    if (daftar.isEmpty) daftar.add(pesan);
    return daftar;
  }
}
