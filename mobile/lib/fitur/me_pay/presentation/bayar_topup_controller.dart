import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/aturan_me_pay.dart';
import '../domain/sinyal_me_pay.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/cek_topup.dart';

/// State layar bayar top up: hitung mundur + polling status tiap 4 detik.
/// Saldo dikreditkan SERVER (webhook / sinkron Midtrans); controller ini hanya
/// menampilkan status terbarunya.
class BayarTopUpController extends ChangeNotifier {
  final CekTopUp _cek;
  final DateTime Function() _sekarang;

  BayarTopUpController({
    required this.transaksi,
    required CekTopUp cek,
    this.intervalPolling = const Duration(seconds: 4),
    DateTime Function()? sekarang,
  }) : _cek = cek,
       _sekarang = sekarang ?? DateTime.now {
    _hitungSisa();
  }

  final Duration intervalPolling;
  TransaksiMePay transaksi;
  int detikSisa = 0;
  bool sedangMengecek = false;
  String pesanGalat = '';

  Timer? _timerPolling;
  Timer? _timerHitungMundur;
  bool _dibuang = false;

  bool get berhasil => transaksi.berhasil;
  bool get gagal => transaksi.status == 'gagal';

  /// Kedaluwarsa menurut server ATAU hitung mundur lokal habis.
  bool get kedaluwarsa =>
      !berhasil &&
      !gagal &&
      (transaksi.status == 'kedaluwarsa' || detikSisa <= 0);

  bool get aktifMenunggu => !berhasil && !gagal && !kedaluwarsa;

  String get waktuSisa => AturanMePay.formatWaktu(detikSisa);

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  void _hitungSisa() {
    final batas = transaksi.kedaluwarsaPada;
    detikSisa = batas == null
        ? 0
        : batas.difference(_sekarang()).inSeconds.clamp(0, 86400);
  }

  /// Mulai hitung mundur dan polling (cek langsung sekali).
  void mulai() {
    _timerHitungMundur?.cancel();
    _timerHitungMundur = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!aktifMenunggu) return;
      _hitungSisa();
      _kabari();
    });

    _timerPolling?.cancel();
    _timerPolling = Timer.periodic(intervalPolling, (_) => periksa());
    periksa();
  }

  /// Cek status ke server. Aman dipanggil dari tombol "Cek status" maupun timer.
  Future<void> periksa() async {
    if (sedangMengecek || berhasil || gagal) return;
    sedangMengecek = true;

    final hasil = await _cek(transaksi.referensi);
    if (_dibuang) return;
    sedangMengecek = false;

    switch (hasil) {
      case Sukses(:final data):
        pesanGalat = '';
        transaksi = _gabung(transaksi, data);
        if (berhasil) {
          SinyalMePay.beritahu();
          _hentikan();
        } else if (gagal) {
          _hentikan();
        }
      case Gagal(:final pesan):
        // Gangguan sesaat tidak menghentikan polling.
        pesanGalat = pesan;
    }
    _hitungSisa();
    _kabari();
  }

  /// Respons status tidak membawa QR/VA lagi bila sudah selesai: pertahankan yang lama.
  TransaksiMePay _gabung(TransaksiMePay lama, TransaksiMePay baru) {
    return TransaksiMePay(
      id: baru.id,
      referensi: baru.referensi,
      jenis: baru.jenis,
      arah: baru.arah,
      status: baru.status,
      nominal: baru.nominal,
      saldoSesudah: baru.saldoSesudah,
      metode: baru.metode ?? lama.metode,
      keterangan: baru.keterangan ?? lama.keterangan,
      qrUrl: baru.qrUrl ?? lama.qrUrl,
      qrString: baru.qrString ?? lama.qrString,
      vaNumber: baru.vaNumber ?? lama.vaNumber,
      bank: baru.bank ?? lama.bank,
      kedaluwarsaPada: baru.kedaluwarsaPada ?? lama.kedaluwarsaPada,
      dibuatPada: baru.dibuatPada ?? lama.dibuatPada,
    );
  }

  void _hentikan() {
    _timerPolling?.cancel();
    _timerHitungMundur?.cancel();
  }

  @override
  void dispose() {
    _dibuang = true;
    _hentikan();
    super.dispose();
  }
}
