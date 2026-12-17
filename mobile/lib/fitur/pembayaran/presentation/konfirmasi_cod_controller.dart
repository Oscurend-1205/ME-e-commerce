import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../domain/usecases/muat_pesanan_cod.dart';

/// State layar konfirmasi pesanan COD.
class KonfirmasiCodController extends ChangeNotifier {
  final int pesananId;
  final Map<String, dynamic>? dataPesananAwal;
  final MuatPesananCod _muat;

  KonfirmasiCodController({
    required this.pesananId,
    required this.dataPesananAwal,
    required MuatPesananCod muat,
  }) : _muat = muat;

  Pesanan? pesanan;
  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    pesanGalat = '';
    _kabari();

    final hasil = await _muat(pesananId, dataPesananAwal);
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        pesanan = data;
        keadaan = KeadaanMuat.berhasil;
      case Gagal(:final pesan, :final kode):
        if (kode == '404') {
          keadaan = KeadaanMuat.kosong;
        } else {
          pesanGalat = pesan;
          keadaan = KeadaanMuat.galat;
        }
    }
    _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
