import '../../../models/produk.dart';

/// Aturan murni halaman rincian produk (tanpa Flutter).
class AturanRincianProduk {
  const AturanRincianProduk._();

  /// Varian awal: yang pertama berstok, bila tidak ada maka varian pertama.
  /// Null bila produk tanpa varian.
  static Varian? varianAwal(Produk produk) {
    final daftar = produk.varian;
    if (daftar == null || daftar.isEmpty) return null;
    final tersedia = daftar.where((v) => v.stok > 0);
    return tersedia.isNotEmpty ? tersedia.first : daftar.first;
  }

  /// Produk bisa dibeli bila tersedia dan varian terpilih masih berstok.
  static bool bisaBeli(Produk? produk, Varian? varian) =>
      produk != null && produk.tersedia && varian != null && varian.stok > 0;

  /// Batas atas kuantitas: stok varian, kalau tak ada stok produk, kalau tak
  /// ada 99.
  static int stokMaksimal(Produk? produk, Varian? varian) =>
      varian?.stok ?? produk?.stok ?? 99;

  /// Stok tipis (<= 3) ditandai merah di UI.
  static bool stokMenipis(Varian varian) => varian.stok <= 3;

  /// Apakah [jumlahBaru] valid. Mengembalikan null bila boleh, atau pesan
  /// penolakan. `jumlahBaru < 1` ditolak diam-diam (pesan kosong).
  static String? tolakJumlah(int jumlahBaru, int maksimum) {
    if (jumlahBaru < 1) return '';
    if (jumlahBaru > maksimum) {
      return 'Jumlah maksimal sesuai stok varian ($maksimum).';
    }
    return null;
  }

  static int total(Produk? produk, int jumlah) => (produk?.harga ?? 0) * jumlah;

  /// Validasi sebelum menambah ke tas (setelah gerbang login).
  static ValidasiTambah validasiTambah(Produk? produk, Varian? varian) {
    if (produk == null || varian == null)
      return ValidasiTambah.belumPilihVarian;
    if (varian.stok <= 0) return ValidasiTambah.varianHabis;
    return ValidasiTambah.boleh;
  }
}

enum ValidasiTambah { boleh, belumPilihVarian, varianHabis }
