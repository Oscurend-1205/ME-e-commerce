import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/aturan_me_pay.dart';
import '../domain/dompet_me_pay.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/buat_topup.dart';

/// State layar pilih nominal & metode top up (hanya QRIS atau Virtual Account).
class TopUpMePayController extends ChangeNotifier {
  final BuatTopUp _buat;
  final DompetMePay dompet;

  TopUpMePayController({required BuatTopUp buat, required this.dompet})
    : _buat = buat {
    if (dompet.bankVa.isNotEmpty) bank = dompet.bankVa.first.kode;
  }

  int? nominal;

  /// `qris` | `va`
  String metode = 'qris';
  String? bank;

  bool sedangMemproses = false;
  String pesanGalat = '';

  /// Galat nominal baru ditampilkan setelah pengguna mulai mengisi / menekan lanjut.
  bool _sudahDisentuh = false;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  String? get galatNominal =>
      _sudahDisentuh ? AturanMePay.validasiNominal(nominal, dompet) : null;

  bool get bisaLanjut =>
      !sedangMemproses &&
      AturanMePay.validasiNominal(nominal, dompet) == null &&
      (metode == 'qris' || (bank != null && bank!.isNotEmpty));

  void ubahNominalDariTeks(String teks) {
    nominal = AturanMePay.parseNominal(teks);
    _sudahDisentuh = true;
    pesanGalat = '';
    _kabari();
  }

  void pilihNominal(int nilai) {
    nominal = nilai;
    _sudahDisentuh = true;
    pesanGalat = '';
    _kabari();
  }

  void pilihMetode(String nilai) {
    metode = nilai;
    pesanGalat = '';
    _kabari();
  }

  void pilihBank(String kode) {
    bank = kode;
    pesanGalat = '';
    _kabari();
  }

  /// Buat tagihan. Galat ditampilkan lewat [pesanGalat]; hasil dikembalikan ke UI.
  Future<Hasil<TransaksiMePay>?> lanjut() async {
    _sudahDisentuh = true;
    if (sedangMemproses) return null;

    sedangMemproses = true;
    pesanGalat = '';
    _kabari();

    final hasil = await _buat(
      dompet: dompet,
      nominal: nominal,
      metode: metode,
      bank: bank,
    );
    if (_dibuang) return hasil;

    sedangMemproses = false;
    if (hasil case Gagal(:final pesan)) pesanGalat = pesan;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
