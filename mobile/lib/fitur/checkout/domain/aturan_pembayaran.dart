import '../../../models/metode_pembayaran.dart';

/// Aturan bisnis metode pembayaran.
class AturanPembayaran {
  AturanPembayaran._();

  /// Batas nilai pesanan untuk COD.
  static const int batasCod = 2500000;

  static const _kodeCodPasti = {
    'tunai_di_tempat',
    'cod',
    'cash_on_delivery',
    'cash-on-delivery',
  };

  /// Dikenali sebagai COD saat membuat pesanan (kode harus persis).
  static bool kodeCod(String kode) => _kodeCodPasti.contains(kode);

  /// Dipakai di daftar pilihan (lebih longgar: mengandung `cod`/`tunai`).
  static bool metodeCod(MetodePembayaran m) =>
      m.kode == 'tunai_di_tempat' ||
      m.kode.contains('cod') ||
      m.kode.contains('tunai');

  static bool codMelebihiBatas(MetodePembayaran m, int total) =>
      metodeCod(m) && total > batasCod;

  /// Hanya Midtrans dan COD yang ditawarkan.
  static List<MetodePembayaran> tersedia(List<MetodePembayaran> semua) {
    return semua.where((m) {
      final kode = m.kode.toLowerCase().trim();
      return kode == 'midtrans' || _kodeCodPasti.contains(kode);
    }).toList();
  }
}
