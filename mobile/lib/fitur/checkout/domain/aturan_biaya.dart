/// Biaya penanganan per pesanan. Nilai sebenarnya diatur admin dan dihitung
/// server; angka ini hanya cadangan tampilan bila pengaturan tak terbaca.
class AturanBiaya {
  static const int penangananBawaan = 5000;

  static int penangananDariPengaturan(Object? nilai) {
    if (nilai is num && nilai >= 0) return nilai.toInt();
    if (nilai is String) {
      final n = int.tryParse(nilai);
      if (n != null && n >= 0) return n;
    }
    return penangananBawaan;
  }
}
