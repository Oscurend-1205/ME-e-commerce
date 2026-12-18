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

  static bool metodeMePay(MetodePembayaran m) =>
      m.kode.toLowerCase().trim() == 'me_pay';

  /// Hanya Midtrans, ME Pay, dan COD yang ditawarkan (urutan: Midtrans, ME Pay,
  /// lalu COD; urutan dari server dipertahankan di dalam tiap kelompok).
  static List<MetodePembayaran> tersedia(List<MetodePembayaran> semua) {
    final midtrans = <MetodePembayaran>[];
    final mePay = <MetodePembayaran>[];
    final lainnya = <MetodePembayaran>[];
    for (final m in semua) {
      final kode = m.kode.toLowerCase().trim();
      if (kode == 'midtrans') {
        midtrans.add(m);
      } else if (kode == 'me_pay') {
        mePay.add(m);
      } else if (_kodeCodPasti.contains(kode)) {
        lainnya.add(m);
      }
    }
    return [...midtrans, ...mePay, ...lainnya];
  }
}
