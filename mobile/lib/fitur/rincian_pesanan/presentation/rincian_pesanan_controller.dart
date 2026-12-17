import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../domain/aturan_rincian_pesanan.dart';
import '../domain/usecases/alihkan_pesanan_ke_cod.dart';
import '../domain/usecases/muat_rincian_pesanan.dart';
import '../domain/usecases/sinkronkan_pembayaran.dart';
import '../domain/usecases/ubah_status_pesanan.dart';

/// Status layar Rincian Pesanan (tanpa setState, tanpa akses API langsung).
class RincianPesananController extends ChangeNotifier {
  final int pesananId;
  final MuatRincianPesanan _muat;
  final SinkronkanPembayaran _sinkron;
  final UbahStatusPesanan _ubahStatus;
  final AlihkanPesananKeCod _alihkanKeCod;
  final bool Function() _sudahLogin;

  RincianPesananController({
    required this.pesananId,
    required MuatRincianPesanan muat,
    required SinkronkanPembayaran sinkron,
    required UbahStatusPesanan ubahStatus,
    required AlihkanPesananKeCod alihkanKeCod,
    required bool Function() sudahLogin,
  }) : _muat = muat,
       _sinkron = sinkron,
       _ubahStatus = ubahStatus,
       _alihkanKeCod = alihkanKeCod,
       _sudahLogin = sudahLogin;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  Pesanan? pesanan;
  bool sedangMemperbaruiStatus = false;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> mulai() async {
    if (_sudahLogin()) {
      await muat();
    } else {
      keadaan = KeadaanMuat.kosong;
      _kabari();
    }
  }

  Future<void> saatAuthBerubah() async {
    if (_sudahLogin()) {
      await muat();
    } else {
      pesanan = null;
      keadaan = KeadaanMuat.kosong;
      _kabari();
    }
  }

  Future<void> muat() async {
    if (!_sudahLogin()) {
      keadaan = KeadaanMuat.kosong;
      _kabari();
      return;
    }
    keadaan = KeadaanMuat.memuat;
    _kabari();

    final hasil = await _muat(pesananId);
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        pesanan = data;
        keadaan = KeadaanMuat.berhasil;
        _kabari();
        // Masih menunggu bayar tapi server sudah berubah → muat ulang.
        if (await _sinkron(data) && !_dibuang) await muat();
      case Gagal(:final pesan, :final kode):
        keadaan = kode == '404' ? KeadaanMuat.kosong : KeadaanMuat.galat;
        pesanGalat = pesan;
        _kabari();
    }
  }

  /// Pemuatan latar (timer / sinyal FCM).
  Future<void> muatSenyap() async {
    if (keadaan != KeadaanMuat.berhasil) return;
    final hasil = await _muat(pesananId);
    if (_dibuang || sedangMemperbaruiStatus) return;
    if (hasil case Sukses(:final data)) {
      if (!AturanRincianPesanan.adaPerubahan(pesanan, data)) return;
      pesanan = data;
      keadaan = KeadaanMuat.berhasil;
      _kabari();
    }
  }

  /// Mengubah status lalu memuat ulang rincian bila sukses.
  Future<Hasil<void>> ubahStatus(String statusBaru) async {
    sedangMemperbaruiStatus = true;
    _kabari();
    final hasil = await _ubahStatus(pesananId, statusBaru);
    sedangMemperbaruiStatus = false;
    _kabari();
    if (hasil is Sukses && !_dibuang) await muat();
    return hasil;
  }

  /// Sukses berisi data pesanan terbaru untuk halaman konfirmasi COD.
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(String alasan) async {
    sedangMemperbaruiStatus = true;
    _kabari();
    final hasil = await _alihkanKeCod(pesananId, alasan: alasan);
    sedangMemperbaruiStatus = false;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
