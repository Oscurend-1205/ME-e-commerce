import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';

/// Aturan murni Beranda (tanpa Flutter).
class AturanBeranda {
  AturanBeranda._();

  /// Jumlah produk pada rail "Baru tiba".
  static const int jumlahBaruTiba = 6;

  /// Banner cadangan bila server belum mengirim apa pun.
  static const List<HeroBannerModel> bannerBawaan = [
    HeroBannerModel(
      id: 0,
      judul: 'ME Minimalism',
      subjudul: 'Siluet bersih, linen premium, dan palet monokrom abadi.',
      koleksi: 'Atelier Édition 2026',
      gambar: '',
      gambarUrl: '',
      urutan: 1,
    ),
  ];

  /// Enam produk dengan id terbesar (terbaru lebih dulu).
  static List<Produk> urutkanTerbaru(List<Produk> daftar) {
    final hasil = List<Produk>.of(daftar)..sort((a, b) => b.id.compareTo(a.id));
    return hasil.take(jumlahBaruTiba).toList();
  }

  static final RegExp _pola = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Validasi email sederhana untuk pendaftaran ME Privé.
  static bool emailValid(String email) => _pola.hasMatch(email.trim());
}
