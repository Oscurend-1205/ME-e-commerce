import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../domain/aturan_pembayaran_berhasil.dart';
import '../domain/usecases/muat_pesanan_berhasil.dart';

/// State layar "pembayaran berhasil".
class PembayaranBerhasilController extends ChangeNotifier {
  final int pesananId;
  final MuatPesananBerhasil _muat;
  final String Function() _namaPengguna;
  final VoidCallback _segarkanKeranjangDanKatalog;

  PembayaranBerhasilController({
    required this.pesananId,
    required MuatPesananBerhasil muat,
    required String Function() namaPengguna,
    required VoidCallback segarkanKeranjangDanKatalog,
  }) : _muat = muat,
       _namaPengguna = namaPengguna,
       _segarkanKeranjangDanKatalog = segarkanKeranjangDanKatalog;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  Pesanan? pesanan;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  String get namaDepan => AturanPembayaranBerhasil.namaDepan(_namaPengguna());
  String get labelStatus =>
      AturanPembayaranBerhasil.labelStatus(pesanan?.status);
  String get estimasiKedatangan =>
      AturanPembayaranBerhasil.estimasiKedatangan(pesanan?.createdAt);

  /// Muat pesanan, lalu segarkan badge keranjang: keranjang sudah dikosongkan
  /// server saat checkout, jadi badge dihitung ulang agar sesuai.
  Future<void> mulai() {
    final muatan = muatPesanan();
    _segarkanKeranjangDanKatalog();
    return muatan;
  }

  Future<void> muatPesanan() async {
    keadaan = KeadaanMuat.memuat;
    _kabari();

    final hasil = await _muat(pesananId);

    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        pesanan = data;
        keadaan = KeadaanMuat.berhasil;
      case Gagal(:final pesan):
        keadaan = KeadaanMuat.galat;
        pesanGalat = pesan;
    }
    _kabari();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
