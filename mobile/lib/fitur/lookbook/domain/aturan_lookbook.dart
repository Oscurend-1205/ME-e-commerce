import '../../../models/lookbook.dart';

/// Aturan murni Lookbook (tanpa Flutter).
class AturanLookbook {
  AturanLookbook._();

  /// Urutkan edisi menaik menurut `urutan` (salinan baru).
  static List<LookbookItem> urutkan(List<LookbookItem> daftar) =>
      List<LookbookItem>.of(daftar)
        ..sort((a, b) => a.urutan.compareTo(b.urutan));

  /// Pecah cerita menjadi paragraf: potong per baris, buang yang kosong.
  static List<String> paragraf(String cerita) => cerita
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  /// Label nomor edisi di kop sampul, mis. "ME LOOKBOOK — 01/05".
  static String labelNomor(int nomor, int total) =>
      'ME LOOKBOOK — ${nomor.toString().padLeft(2, '0')}/${total.toString().padLeft(2, '0')}';
}
