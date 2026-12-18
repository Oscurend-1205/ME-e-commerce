import 'transaksi_me_pay.dart';

class OpsiBankVa {
  final String kode;
  final String nama;
  const OpsiBankVa({required this.kode, required this.nama});

  factory OpsiBankVa.fromJson(Map<String, dynamic> json) => OpsiBankVa(
    kode: json['kode'] as String? ?? '',
    nama: json['nama'] as String? ?? '',
  );
}

/// Saldo dompet ME Pay beserta batas yang ditetapkan server.
class DompetMePay {
  final int saldo;
  final int minTopUp;
  final int maksTopUp;
  final int maksSaldo;
  final List<OpsiBankVa> bankVa;
  final List<TransaksiMePay> transaksiTerakhir;

  const DompetMePay({
    required this.saldo,
    this.minTopUp = 10000,
    this.maksTopUp = 2000000,
    this.maksSaldo = 10000000,
    this.bankVa = const [],
    this.transaksiTerakhir = const [],
  });

  static int _angka(Object? nilai, int bawaan) =>
      nilai is int ? nilai : int.tryParse('$nilai') ?? bawaan;

  factory DompetMePay.fromJson(Map<String, dynamic> json) => DompetMePay(
    saldo: _angka(json['saldo'], 0),
    minTopUp: _angka(json['min_topup'], 10000),
    maksTopUp: _angka(json['maks_topup'], 2000000),
    maksSaldo: _angka(json['maks_saldo'], 10000000),
    bankVa: (json['bank_va'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(OpsiBankVa.fromJson)
        .toList(),
    transaksiTerakhir: (json['transaksi_terakhir'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TransaksiMePay.fromJson)
        .toList(),
  );

  /// Sisa kekurangan saldo untuk membayar [total]; 0 bila cukup.
  int kekuranganUntuk(int total) => total > saldo ? total - saldo : 0;

  bool cukupUntuk(int total) => saldo >= total;
}

/// Satu halaman riwayat mutasi.
class RiwayatMePay {
  final List<TransaksiMePay> transaksi;
  final int halaman;
  final int totalHalaman;

  const RiwayatMePay({
    required this.transaksi,
    required this.halaman,
    required this.totalHalaman,
  });

  bool get adaLagi => halaman < totalHalaman;

  factory RiwayatMePay.fromJson(Map<String, dynamic> json) => RiwayatMePay(
    transaksi: (json['transaksi'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TransaksiMePay.fromJson)
        .toList(),
    halaman: _int(json['halaman'], 1),
    totalHalaman: _int(json['total_halaman'], 1),
  );

  static int _int(Object? v, int bawaan) =>
      v is int ? v : int.tryParse('$v') ?? bawaan;
}
