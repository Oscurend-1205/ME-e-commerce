/// Aturan murni halaman pembayaran Midtrans Snap (tanpa Flutter/plugin).
class AturanMidtrans {
  const AturanMidtrans._();

  /// Selang polling status otomatis (responsif saat bayar via simulator).
  static const Duration intervalPolling = Duration(seconds: 4);

  /// Batas total pesanan agar boleh dialihkan ke COD.
  static const int batasCod = 2500000;

  static const List<String> alasanCod = [
    'Saldo e-wallet / rekening tidak mencukupi',
    'Midtrans mengalami kendala koneksi',
    'Lebih nyaman membayar tunai saat barang tiba',
    'Tidak memiliki metode pembayaran online',
    'Alasan lainnya (tulis di bawah)',
  ];

  static const String alasanCodBawaan =
      'Pengguna memilih COD dari Midtrans Snap';

  static bool codDiizinkan(int total) => total <= batasCod;

  /// Status pesanan yang berarti pembayaran sudah diterima server.
  static bool statusSelesaiBayar(String status) {
    return const [
      'menunggu_konfirmasi',
      'dibayar',
      'diproses',
      'dikirim',
      'selesai',
    ].contains(status.toLowerCase());
  }

  /// URL yang menandakan Midtrans sudah menyelesaikan transaksi.
  static bool urlPembayaranSelesai(String urlRaw, String nomorPesanan) {
    final url = urlRaw.toLowerCase();
    return url.contains('payment/callback') ||
        url.contains('transaction_status=settlement') ||
        url.contains('transaction_status=capture') ||
        url.contains('order_id=${nomorPesanan.toLowerCase()}');
  }

  /// Snap token efektif: dari argumen halaman, jika kosong dari pesanan.
  static String tokenEfektif(String snapToken, String? snapTokenPesanan) {
    return snapToken.isNotEmpty ? snapToken : (snapTokenPesanan ?? '');
  }

  /// URL pembayaran: redirect dari argumen, lalu dari pesanan, lalu dibangun
  /// dari snap token. Kosong bila tidak ada satu pun.
  static String urlPembayaran({
    required String? redirectUrl,
    required String? redirectUrlPesanan,
    required String snapToken,
    required String? snapTokenPesanan,
    required String basisRedirect,
  }) {
    if (redirectUrl != null && redirectUrl.isNotEmpty) return redirectUrl;
    if (redirectUrlPesanan != null && redirectUrlPesanan.isNotEmpty) {
      return redirectUrlPesanan;
    }
    final token = tokenEfektif(snapToken, snapTokenPesanan);
    if (token.isEmpty) return '';
    return '$basisRedirect/$token';
  }

  /// Alasan akhir: bila memilih "lainnya" dan menulis teks, pakai teks itu.
  static String alasanAkhir(String terpilih, String teksLain) {
    return terpilih.contains('lainnya') && teksLain.isNotEmpty
        ? teksLain
        : terpilih;
  }
}
