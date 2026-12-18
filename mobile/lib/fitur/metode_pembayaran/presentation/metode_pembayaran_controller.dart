import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/metode_pembayaran.dart';
import '../domain/usecases/muat_metode_pembayaran.dart';

/// Status layar Metode Pembayaran (tanpa setState, tanpa akses API langsung).
class MetodePembayaranController extends ChangeNotifier {
  final MuatMetodePembayaran _muat;

  MetodePembayaranController({required MuatMetodePembayaran muat})
    : _muat = muat;

  List<MetodePembayaran> daftar = [];
  bool sedangMemuat = false;
  String? pesanGalat;
  int indeksDipilih = 0;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// Metode yang sedang dipilih, null bila daftar kosong.
  MetodePembayaran? get terpilih =>
      daftar.isEmpty ? null : daftar[indeksDipilih.clamp(0, daftar.length - 1)];

  Future<void> muat() async {
    sedangMemuat = true;
    pesanGalat = null;
    _kabari();

    final hasil = await _muat();
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        daftar = data;
        if (indeksDipilih >= data.length) indeksDipilih = 0;
        sedangMemuat = false;
      case Gagal(:final pesan):
        sedangMemuat = false;
        pesanGalat = pesan;
    }
    _kabari();
  }

  void pilih(int indeks) {
    indeksDipilih = indeks;
    _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
