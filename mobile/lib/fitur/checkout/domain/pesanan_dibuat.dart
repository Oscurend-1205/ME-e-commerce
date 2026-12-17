/// Pesanan yang baru dibuat server dan menentukan langkah pembayaran berikutnya.
class PesananDibuat {
  final int id;
  final String nomorPesanan;
  final int total;
  final String? redirectUrl;
  final String? snapToken;
  final String? qrUrl;
  final String? qrString;
  final String? errorMidtrans;

  /// Data mentah dari server (diteruskan ke layar konfirmasi COD).
  final Map<String, dynamic> mentah;

  const PesananDibuat({
    required this.id,
    required this.nomorPesanan,
    required this.total,
    required this.mentah,
    this.redirectUrl,
    this.snapToken,
    this.qrUrl,
    this.qrString,
    this.errorMidtrans,
  });

  static int _angka(Object? nilai) =>
      nilai is int ? nilai : int.tryParse('$nilai') ?? 0;

  factory PesananDibuat.fromJson(Map<String, dynamic> json) => PesananDibuat(
    id: _angka(json['id']),
    nomorPesanan: json['nomor_pesanan'] as String? ?? '',
    total: _angka(json['total']),
    redirectUrl: json['redirect_url'] as String?,
    snapToken: json['snap_token'] as String?,
    qrUrl: json['qr_url'] as String?,
    qrString: json['qr_string'] as String?,
    errorMidtrans: json['error_midtrans']?.toString(),
    mentah: json,
  );

  bool get punyaSnapToken => snapToken != null && snapToken!.isNotEmpty;
}
