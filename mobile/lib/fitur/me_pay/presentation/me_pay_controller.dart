import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../domain/dompet_me_pay.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/muat_dompet.dart';
import '../domain/usecases/muat_riwayat.dart';

/// State layar ME Pay (saldo + riwayat mutasi) dan kartu saldo di profil.
/// Tanpa setState & tanpa akses API langsung.
class MePayController extends ChangeNotifier {
  final MuatDompet _muatDompet;
  final MuatRiwayat _muatRiwayat;

  MePayController({
    required MuatDompet muatDompet,
    required MuatRiwayat muatRiwayat,
  }) : _muatDompet = muatDompet,
       _muatRiwayat = muatRiwayat;

  DompetMePay? dompet;
  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';

  final List<TransaksiMePay> riwayat = [];
  int _halaman = 0;
  bool adaLagi = false;
  bool sedangMuatLagi = false;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  bool get sedangMemuat => keadaan == KeadaanMuat.memuat;
  bool get galat => keadaan == KeadaanMuat.galat;

  /// Buang data akun sebelumnya (dipanggil saat keluar akun).
  void kosongkan() {
    dompet = null;
    riwayat.clear();
    _halaman = 0;
    adaLagi = false;
    keadaan = KeadaanMuat.memuat;
    pesanGalat = '';
    _kabari();
  }

  /// Hanya saldo (kartu ringkas di profil). [senyap] = tanpa layar muat ulang.
  Future<void> muatSaldo({bool senyap = false}) async {
    if (!senyap || dompet == null) {
      keadaan = KeadaanMuat.memuat;
      pesanGalat = '';
      _kabari();
    }

    final hasil = await _muatDompet();
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        dompet = data;
        keadaan = KeadaanMuat.berhasil;
        pesanGalat = '';
      case Gagal(:final pesan):
        // Saat muat senyap gagal, saldo terakhir yang diketahui tetap ditampilkan.
        if (dompet == null || !senyap) {
          keadaan = KeadaanMuat.galat;
          pesanGalat = pesan;
        }
    }
    _kabari();
  }

  /// Saldo + halaman pertama riwayat (layar ME Pay, tarik-untuk-segarkan).
  Future<void> muat({bool senyap = false}) async {
    if (!senyap || dompet == null) {
      keadaan = KeadaanMuat.memuat;
      pesanGalat = '';
      _kabari();
    }

    final hasil = await Future.wait([_muatDompet(), _muatRiwayat(halaman: 1)]);
    if (_dibuang) return;

    final hasilDompet = hasil[0] as Hasil<DompetMePay>;
    final hasilRiwayat = hasil[1] as Hasil<RiwayatMePay>;

    switch (hasilDompet) {
      case Sukses(:final data):
        dompet = data;
        keadaan = KeadaanMuat.berhasil;
        pesanGalat = '';
      case Gagal(:final pesan):
        if (dompet == null || !senyap) {
          keadaan = KeadaanMuat.galat;
          pesanGalat = pesan;
        }
    }

    if (hasilRiwayat case Sukses(:final data)) {
      riwayat
        ..clear()
        ..addAll(data.transaksi);
      _halaman = data.halaman;
      adaLagi = data.adaLagi;
    }
    _kabari();
  }

  Future<void> muatLagi() async {
    if (sedangMuatLagi || !adaLagi) return;
    sedangMuatLagi = true;
    _kabari();

    final hasil = await _muatRiwayat(halaman: _halaman + 1);
    if (_dibuang) return;

    if (hasil case Sukses(:final data)) {
      riwayat.addAll(data.transaksi);
      _halaman = data.halaman;
      adaLagi = data.adaLagi;
    }
    sedangMuatLagi = false;
    _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
