/// Aturan murni pembayaran QRIS.
class AturanQris {
  const AturanQris._();

  static const Duration intervalPolling = Duration(seconds: 4);

  /// Masa berlaku QRIS bawaan: 15 menit.
  static const int detikBawaan = 15 * 60;

  /// Pembayaran online dianggap berhasil begitu gateway mengabarkan
  /// settlement/capture — backend memindahkannya langsung ke 'dibayar'.
  static bool pembayaranDiterima(String status) =>
      status == 'dibayar' ||
      status == 'diproses' ||
      status == 'dikirim' ||
      status == 'selesai';

  /// Sisa detik dari [expiredAt]; bawaan 15 menit bila kosong, tidak valid,
  /// atau sudah lewat.
  static int detikSisaAwal(String? expiredAt, DateTime sekarang) {
    if (expiredAt != null && expiredAt.isNotEmpty) {
      try {
        final exp = DateTime.parse(expiredAt);
        final sisa = exp.difference(sekarang).inSeconds;
        if (sisa > 0) return sisa;
      } catch (_) {}
    }
    return detikBawaan;
  }

  static String formatWaktu(int totalDetik) {
    final menit = (totalDetik ~/ 60).toString().padLeft(2, '0');
    final detik = (totalDetik % 60).toString().padLeft(2, '0');
    return '$menit:$detik';
  }

  /// String QRIS: dari server, atau placeholder bila kosong.
  static String stringQrEfektif({
    required String? qrString,
    required String nomorPesanan,
    required int total,
  }) {
    if (qrString != null && qrString.isNotEmpty) return qrString;
    return '00020101021226590014ID.LINKAJA.WWW01189360091400000000010215${nomorPesanan}52045411530336054${total.toString().length.toString().padLeft(2, '0')}${total}5802ID5914ME ATELIER STORE6007JAKARTA6304';
  }

  /// URL gambar QR: dari server, atau dibangkitkan dari [stringQr].
  static String urlQrEfektif({
    required String? qrUrl,
    required String stringQr,
  }) {
    if (qrUrl != null && qrUrl.isNotEmpty) return qrUrl;
    return 'https://api.qrserver.com/v1/create-qr-code/?size=400x400&margin=15&data=${Uri.encodeComponent(stringQr)}';
  }

  static bool qrResmiMidtrans(String? qrUrl) =>
      qrUrl != null && qrUrl.isNotEmpty && qrUrl.contains('midtrans.com');

  /// Gambar cadangan bila QR utama gagal dimuat.
  static String urlQrCadangan(String nomorPesanan) =>
      'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=QRIS-$nomorPesanan';

  static const String urlSimulator =
      'https://simulator.sandbox.midtrans.com/qris/index';
}
