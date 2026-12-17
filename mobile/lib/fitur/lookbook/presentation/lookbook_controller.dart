import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/lookbook.dart';
import '../../../motion/motion_tokens.dart';
import '../domain/lookbook_repository.dart';
import '../domain/usecases/muat_lookbook.dart';

/// State layar Lookbook: daftar edisi, status memuat, dan galat.
class LookbookController extends ChangeNotifier {
  final MuatLookbook _muat;

  LookbookController(LookbookRepository repositori)
    : _muat = MuatLookbook(repositori);

  List<LookbookItem> edisi = [];
  bool memuat = true;
  String? galat;

  /// Animasi masuk hanya sekali.
  bool animasiMasuk = true;

  Timer? _animasiTimer;
  bool _dibuang = false;

  /// Mulai pemuatan pertama dan jadwalkan akhir animasi masuk.
  void mulai() {
    muat();
    _animasiTimer = Timer(MotionDur.reveal, () {
      if (!_dibuang) animasiMasuk = false;
    });
  }

  void _beritahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    _animasiTimer?.cancel();
    super.dispose();
  }

  Future<void> muat() async {
    memuat = true;
    galat = null;
    _beritahu();
    final hasil = await _muat();
    if (_dibuang) return;
    memuat = false;
    switch (hasil) {
      case Sukses(data: final d):
        edisi = d;
      case Gagal(:final pesan):
        galat = pesan;
    }
    _beritahu();
  }
}
