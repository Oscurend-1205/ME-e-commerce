import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/hasil.dart';
import '../../../models/lokasi.dart';
import '../domain/usecases/cari_destinasi.dart';

/// Status sheet pemilih kota/kecamatan RajaOngkir (pencarian dengan debounce).
class PemilihDestinasiController extends ChangeNotifier {
  final CariDestinasi _cari;
  final Duration _debounce;

  PemilihDestinasiController({
    required CariDestinasi cari,
    String kataAwal = '',
    Duration debounce = const Duration(milliseconds: 450),
  }) : _cari = cari,
       _debounce = debounce,
       kata = TextEditingController(
         text: kataAwal.isNotEmpty ? kataAwal : 'Jakarta',
       );

  final TextEditingController kata;
  List<DestinasiRajaOngkir> hasil = [];
  bool memuat = false;
  String? galat;

  Timer? _timer;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// Cari berdasarkan isian awal.
  Future<void> mulai() => cari(kata.text);

  /// Dipanggil tiap perubahan teks; pencarian ditunda hingga berhenti mengetik.
  void saatKetik(String nilai) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => cari(nilai));
  }

  Future<void> cari(String kataKunci) async {
    if (!CariDestinasi.layak(kataKunci)) return;

    memuat = true;
    galat = null;
    _kabari();

    final r = await _cari(kataKunci);
    if (_dibuang) return;

    switch (r) {
      case Sukses(:final data):
        hasil = data;
        memuat = false;
      case Gagal(:final pesan):
        memuat = false;
        galat = pesan;
    }
    _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    _timer?.cancel();
    kata.dispose();
    super.dispose();
  }
}
