/// Satu baris buku besar ME Pay (top up, pembayaran, atau refund).
class TransaksiMePay {
  final int id;
  final String referensi;

  /// `topup` | `pembayaran` | `refund`
  final String jenis;

  /// `masuk` | `keluar`
  final String arah;

  /// `menunggu` | `berhasil` | `gagal` | `kedaluwarsa`
  final String status;
  final int nominal;
  final int? saldoSesudah;

  /// `qris` | `va_bca` | `va_bni` | `va_bri` | `me_pay`
  final String? metode;
  final String? keterangan;
  final String? qrUrl;
  final String? qrString;
  final String? vaNumber;
  final String? bank;
  final DateTime? kedaluwarsaPada;
  final DateTime? dibuatPada;

  const TransaksiMePay({
    required this.id,
    required this.referensi,
    required this.jenis,
    required this.arah,
    required this.status,
    required this.nominal,
    this.saldoSesudah,
    this.metode,
    this.keterangan,
    this.qrUrl,
    this.qrString,
    this.vaNumber,
    this.bank,
    this.kedaluwarsaPada,
    this.dibuatPada,
  });

  static int _angka(Object? nilai) =>
      nilai is int ? nilai : int.tryParse('$nilai') ?? 0;

  static DateTime? _waktu(Object? nilai) =>
      nilai is String ? DateTime.tryParse(nilai)?.toLocal() : null;

  factory TransaksiMePay.fromJson(Map<String, dynamic> json) => TransaksiMePay(
    id: _angka(json['id']),
    referensi: json['referensi'] as String? ?? '',
    jenis: json['jenis'] as String? ?? '',
    arah: json['arah'] as String? ?? '',
    status: json['status'] as String? ?? '',
    nominal: _angka(json['nominal']),
    saldoSesudah: json['saldo_sesudah'] == null
        ? null
        : _angka(json['saldo_sesudah']),
    metode: json['metode'] as String?,
    keterangan: json['keterangan'] as String?,
    qrUrl: json['qr_url'] as String?,
    qrString: json['qr_string'] as String?,
    vaNumber: json['va_number'] as String?,
    bank: json['bank'] as String?,
    kedaluwarsaPada: _waktu(json['kedaluwarsa_pada']),
    dibuatPada: _waktu(json['dibuat_pada']),
  );

  bool get masuk => arah == 'masuk';
  bool get berhasil => status == 'berhasil';
  bool get menunggu => status == 'menunggu';
  bool get topUp => jenis == 'topup';
  bool get pakaiQris => metode == 'qris';
  bool get pakaiVa => (metode ?? '').startsWith('va_');
}
