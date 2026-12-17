import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../domain/kategori_pesanan.dart';
import '../domain/usecases/beli_lagi.dart';
import '../domain/usecases/muat_riwayat_pesanan.dart';
import '../domain/usecases/periksa_pembayaran_tertunda.dart';

/// Status layar Pesanan Saya (tanpa setState, tanpa akses API langsung).
class RiwayatPesananController extends ChangeNotifier {
  final MuatRiwayatPesanan _muat;
  final PeriksaPembayaranTertunda _periksa;
  final BeliLagi _beliLagi;
  final bool Function() _sudahLogin;
  final Future<void> Function() _sinkronkanTas;

  RiwayatPesananController({
    required MuatRiwayatPesanan muat,
    required PeriksaPembayaranTertunda periksa,
    required BeliLagi beliLagi,
    required bool Function() sudahLogin,
    required Future<void> Function() sinkronkanTas,
  }) : _muat = muat,
       _periksa = periksa,
       _beliLagi = beliLagi,
       _sudahLogin = sudahLogin,
       _sinkronkanTas = sinkronkanTas;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  List<Pesanan> semua = [];
  TabPesanan tab = TabPesanan.proses;
  bool modeCari = false;
  String kataKunci = '';

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  int jumlahTab(TabPesanan t) => KategoriPesanan.saring(semua, t).length;

  List<Pesanan> get tampil =>
      KategoriPesanan.saring(semua, tab, kataKunci: kataKunci);

  /// Panggil sekali saat layar dibuka.
  Future<void> mulai() async {
    if (_sudahLogin()) {
      await muat();
    } else {
      keadaan = KeadaanMuat.kosong;
      _kabari();
    }
  }

  /// Status login/token berubah.
  Future<void> saatAuthBerubah() async {
    if (_sudahLogin()) {
      await muat();
    } else {
      semua = [];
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

    final hasil = await _muat();
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        semua = data;
        keadaan = KeadaanMuat.berhasil;
        _kabari();
        // Pesanan menunggu bayar yang statusnya sudah berubah → muat ulang.
        if (await _periksa(data) && !_dibuang) await muat();
      case Gagal(:final pesan):
        keadaan = KeadaanMuat.galat;
        pesanGalat = pesan;
        _kabari();
    }
  }

  /// Pemuatan latar (timer / sinyal FCM): hanya memperbarui bila ada perubahan.
  Future<void> muatSenyap() async {
    if (keadaan != KeadaanMuat.berhasil) return;
    final hasil = await _muat();
    if (_dibuang) return;
    if (hasil case Sukses(:final data)) {
      if (!KategoriPesanan.samaStatus(semua, data)) {
        semua = data;
        keadaan = KeadaanMuat.berhasil;
        _kabari();
      }
    }
  }

  void pilihTab(TabPesanan t) {
    tab = t;
    _kabari();
  }

  void alihkanCari() {
    modeCari = !modeCari;
    if (!modeCari) kataKunci = '';
    _kabari();
  }

  void ubahKataKunci(String v) {
    kataKunci = v;
    _kabari();
  }

  /// Kembali ke tab awal tanpa filter.
  void setelUlang() {
    tab = TabPesanan.proses;
    modeCari = false;
    kataKunci = '';
    _kabari();
  }

  /// Sukses berisi jumlah item yang masuk ke tas.
  Future<Hasil<int>> beliLagi(Pesanan pesanan) async {
    final hasil = await _beliLagi(pesanan);
    await _sinkronkanTas();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
