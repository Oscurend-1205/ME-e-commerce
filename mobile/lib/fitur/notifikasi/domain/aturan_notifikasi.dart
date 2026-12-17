/// Aturan murni pusat notifikasi.
class AturanNotifikasi {
  AturanNotifikasi._();

  /// "14:05" untuk hari ini, "Kemarin", atau "12/03".
  static String formatWaktu(DateTime waktu, DateTime sekarang) {
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final tanggal = DateTime(waktu.year, waktu.month, waktu.day);
    String dua(int n) => n.toString().padLeft(2, '0');
    if (tanggal == hariIni) return '${dua(waktu.hour)}:${dua(waktu.minute)}';
    if (hariIni.difference(tanggal).inDays == 1) return 'Kemarin';
    return '${dua(waktu.day)}/${dua(waktu.month)}';
  }

  /// Notifikasi pesanan membuka riwayat pesanan hanya bila punya nomor pesanan.
  static bool bisaDibuka(String? nomorPesanan) => nomorPesanan != null;
}
