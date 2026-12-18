import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/aturan_qris.dart';
import '../domain/usecases/cek_status_pembayaran.dart';
import '../domain/usecases/simulasi_bayar.dart';

/// State layar pembayaran QRIS: hitung mundur, polling status tiap 4 detik.
class PembayaranQrisController extends ChangeNotifier {
  final int pesananId;
  final String nomorPesanan;

  final CekStatusPembayaran _cekStatus;
  final SimulasiBayar _simulasi;

  /// Dipanggil sekali saat status berubah menjadi sudah dibayar
  /// (halaman menampilkan toast lalu berpindah layar).
  final VoidCallback saatPembayaranDiterima;

  PembayaranQrisController({
    required this.pesananId,
    required this.nomorPesanan,
    String? expiredAt,
    required CekStatusPembayaran cekStatus,
    required SimulasiBayar simulasi,
    required this.saatPembayaranDiterima,
    DateTime Function()? sekarang,
  }) : _cekStatus = cekStatus,
       _simulasi = simulasi,
       detikSisa = AturanQris.detikSisaAwal(
         expiredAt,
         (sekarang ?? DateTime.now)(),
       );

  bool sedangMemproses = false;
  int detikSisa;
  String statusPembayaran = 'menunggu_pembayaran';

  Timer? _timerCekStatus;
  Timer? _timerHitungMundur;
  bool _dibuang = false;

  bool get pembayaranDiterima =>
      AturanQris.pembayaranDiterima(statusPembayaran);

  String get waktuSisa => AturanQris.formatWaktu(detikSisa);

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// Mulai hitung mundur lalu polling status (dan cek langsung sekali).
  void mulai() {
    _mulaiHitungMundur();
    _mulaiCekStatus();
  }

  void _mulaiHitungMundur() {
    _timerHitungMundur = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (detikSisa > 0) {
        detikSisa--;
        _kabari();
      } else {
        timer.cancel();
      }
    });
  }

  void _mulaiCekStatus() {
    // Polling status setiap 4 detik untuk responsivitas instan
    _timerCekStatus = Timer.periodic(
      AturanQris.intervalPolling,
      (_) => cekStatusPembayaran(),
    );
    cekStatusPembayaran();
  }

  Future<void> cekStatusPembayaran() async {
    final status = await _cekStatus(nomorPesanan);

    if (_dibuang) return;

    if (status != null && status != statusPembayaran) {
      statusPembayaran = status;
      _kabari();

      if (AturanQris.pembayaranDiterima(status)) {
        _timerCekStatus?.cancel();
        _timerHitungMundur?.cancel();
        saatPembayaranDiterima();
      }
    }
  }

  /// Tombol "Saya sudah bayar". True bila dialog konfirmasi perlu ditampilkan
  /// (pembayaran belum terdeteksi).
  Future<bool> sayaSudahBayar() async {
    sedangMemproses = true;
    _kabari();

    await cekStatusPembayaran();

    if (_dibuang) return false;

    sedangMemproses = false;
    _kabari();

    return !pembayaranDiterima;
  }

  /// Simulasi bayar (dev/UTS). Sengaja membiarkan [sedangMemproses] tetap true
  /// sesudahnya, persis perilaku semula.
  Future<void> simulasiBayar() async {
    sedangMemproses = true;
    _kabari();
    await _simulasi(pesananId);
    await cekStatusPembayaran();
  }

  @override
  void dispose() {
    _dibuang = true;
    _timerCekStatus?.cancel();
    _timerHitungMundur?.cancel();
    super.dispose();
  }
}
