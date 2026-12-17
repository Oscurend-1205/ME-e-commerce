import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../domain/aturan_lacak_pengiriman.dart';
import '../domain/usecases/muat_ulang_pesanan.dart';

/// Status layar Lacak Pengiriman: pesanan aktif + pembaruan otomatis
/// (sinyal FCM seketika, polling lambat sebagai cadangan).
class LacakPengirimanController extends ChangeNotifier {
  final MuatUlangPesanan _muat;

  /// Sinyal dorongan (mis. FCM) yang memicu pemuatan senyap.
  final Listenable? _sinyal;
  final Duration _intervalPolling;

  LacakPengirimanController({
    required Pesanan pesananAwal,
    required MuatUlangPesanan muat,
    Listenable? sinyal,
    Duration intervalPolling = const Duration(seconds: 15),
  }) : pesananAktif = pesananAwal,
       _muat = muat,
       _sinyal = sinyal,
       _intervalPolling = intervalPolling;

  Pesanan pesananAktif;
  bool sedangMuatUlang = false;

  Timer? _timer;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// Muat awal, lalu nyalakan polling + dengarkan sinyal.
  void mulai() {
    muatUlang();
    _timer = Timer.periodic(_intervalPolling, (_) => muatUlang(senyap: true));
    _sinyal?.addListener(_saatSinyal);
  }

  void _saatSinyal() => muatUlang(senyap: true);

  /// [senyap] = pemuatan latar: tanpa indikator dan hanya render ulang bila
  /// ada perubahan bermakna.
  Future<void> muatUlang({bool senyap = false}) async {
    if (sedangMuatUlang) return;
    sedangMuatUlang = true;
    if (!senyap) _kabari();
    final hasil = await _muat(pesananAktif.id);
    if (_dibuang) return;
    sedangMuatUlang = false;
    if (hasil case Sukses(:final data)) {
      final berubah = AturanLacakPengiriman.adaPerubahan(pesananAktif, data);
      if (berubah || !senyap) {
        pesananAktif = data;
        _kabari();
        return;
      }
    }
    if (!senyap) _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    _timer?.cancel();
    _sinyal?.removeListener(_saatSinyal);
    super.dispose();
  }
}
