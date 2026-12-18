import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../domain/aturan_midtrans.dart';
import '../domain/usecases/alihkan_pembayaran_ke_cod.dart';
import '../domain/usecases/batalkan_pesanan_bayar.dart';
import '../domain/usecases/cek_status_pembayaran.dart';
import '../domain/usecases/muat_pesanan_pembayaran.dart';
import '../domain/usecases/simulasi_bayar.dart';
import 'pesan_aksi.dart';

/// State layar pembayaran Midtrans Snap: pesanan, polling status tiap 4 detik,
/// alihkan ke COD, batalkan, simulasi dev. WebView tetap diurus halaman.
class PembayaranMidtransController extends ChangeNotifier {
  final int pesananId;
  final String snapToken;
  final String nomorPesanan;
  final String? redirectUrl;
  final int? total;

  final MuatPesananPembayaran _muat;
  final CekStatusPembayaran _cekStatus;
  final SimulasiBayar _simulasi;
  final BatalkanPesananBayar _batalkan;
  final AlihkanPembayaranKeCod _alihkan;
  final String Function() _basisRedirect;

  /// Dipanggil saat pembayaran terdeteksi selesai (halaman berpindah layar).
  final VoidCallback saatSelesaiBayar;

  /// Dipanggil agar halaman menampilkan toast.
  final void Function(PesanAksi) saatPesan;

  /// Dipanggil saat pesanan berhasil dialihkan ke COD.
  final void Function(Map<String, dynamic>? data) saatKonfirmasiCod;

  /// Dipanggil setelah pesanan dibatalkan (halaman menutup layar).
  final VoidCallback saatDibatalkan;

  /// Dipanggil setelah rincian pesanan termuat (halaman memuat ulang URL).
  final VoidCallback saatPesananDimuat;

  PembayaranMidtransController({
    required this.pesananId,
    required this.snapToken,
    required this.nomorPesanan,
    this.redirectUrl,
    this.total,
    required MuatPesananPembayaran muat,
    required CekStatusPembayaran cekStatus,
    required SimulasiBayar simulasi,
    required BatalkanPesananBayar batalkan,
    required AlihkanPembayaranKeCod alihkan,
    required String Function() basisRedirect,
    required this.saatSelesaiBayar,
    required this.saatPesan,
    required this.saatKonfirmasiCod,
    required this.saatDibatalkan,
    required this.saatPesananDimuat,
  }) : _muat = muat,
       _cekStatus = cekStatus,
       _simulasi = simulasi,
       _batalkan = batalkan,
       _alihkan = alihkan,
       _basisRedirect = basisRedirect;

  bool sedangMemuat = true;
  bool sedangMemeriksa = false;
  bool sedangMemprosesAksi = false;
  Pesanan? pesanan;

  Timer? _timerPolling;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  String get urlPembayaran => AturanMidtrans.urlPembayaran(
    redirectUrl: redirectUrl,
    redirectUrlPesanan: pesanan?.redirectUrl,
    snapToken: snapToken,
    snapTokenPesanan: pesanan?.snapToken,
    basisRedirect: _basisRedirect(),
  );

  String get tokenEfektif =>
      AturanMidtrans.tokenEfektif(snapToken, pesanan?.snapToken);

  int get nominalTotal => total ?? pesanan?.total ?? 0;

  bool get codDiizinkan => AturanMidtrans.codDiizinkan(nominalTotal);

  void setSedangMemuat(bool nilai) {
    sedangMemuat = nilai;
    _kabari();
  }

  // ------------------------------------------------------------ polling

  void mulaiPolling() {
    // Polling status otomatis setiap 4 detik untuk responsivitas tinggi
    // saat pembeli membayar via Midtrans Payment Simulator di tab browser lain.
    _timerPolling = Timer.periodic(AturanMidtrans.intervalPolling, (_) {
      periksaStatusTanpaLoading();
    });
  }

  void _hentikanPolling() => _timerPolling?.cancel();

  // -------------------------------------------------------------- muat

  Future<void> muatPesanan() async {
    try {
      final hasil = await _muat(pesananId);
      if (_dibuang) return;
      if (hasil is Sukses<Pesanan>) {
        pesanan = hasil.data;
        _kabari();
        saatPesananDimuat();
      }
    } catch (_) {}
  }

  // ------------------------------------------------------- cek status

  Future<void> periksaStatusTanpaLoading() async {
    if (_dibuang || sedangMemeriksa) return;
    try {
      final status = await _cekStatus(nomorPesanan);
      if (status != null && AturanMidtrans.statusSelesaiBayar(status)) {
        tandaiSelesaiBayar();
      }
    } catch (_) {}
  }

  Future<void> periksaStatusManual() async {
    sedangMemeriksa = true;
    _kabari();
    try {
      final status = await _cekStatus(nomorPesanan);
      if (_dibuang) return;

      if (status != null) {
        if (AturanMidtrans.statusSelesaiBayar(status)) {
          tandaiSelesaiBayar();
          return;
        } else {
          saatPesan(
            PesanAksi(
              'Status: ${status.toUpperCase()} — belum ada konfirmasi pembayaran.',
              JenisPesanAksi.menunggu,
            ),
          );
        }
      } else {
        saatPesan(
          const PesanAksi(
            'Belum ada notifikasi pembayaran dari Midtrans.',
            JenisPesanAksi.menunggu,
          ),
        );
      }
    } catch (e) {
      if (!_dibuang) {
        saatPesan(PesanAksi('Gagal mengecek status: $e', JenisPesanAksi.galat));
      }
    } finally {
      if (!_dibuang) {
        sedangMemeriksa = false;
        _kabari();
      }
    }
  }

  /// Status 'dibayar' sudah ditetapkan server dari Midtrans; aplikasi tidak
  /// boleh menandai lunas sendiri.
  void tandaiSelesaiBayar() {
    _hentikanPolling();
    if (_dibuang) return;
    saatSelesaiBayar();
  }

  Future<void> simulasiBayarDev() async {
    sedangMemeriksa = true;
    _kabari();
    try {
      final hasil = await _simulasi(pesananId);
      if (!_dibuang) {
        if (hasil is Sukses) {
          saatPesan(
            const PesanAksi(
              'Simulasi berhasil! Status pesanan kini LUNAS.',
              JenisPesanAksi.sukses,
            ),
          );
        }
        tandaiSelesaiBayar();
      }
    } catch (e) {
      if (!_dibuang) {
        saatPesan(PesanAksi('Gagal simulasi: $e', JenisPesanAksi.galat));
      }
    } finally {
      if (!_dibuang) {
        sedangMemeriksa = false;
        _kabari();
      }
    }
  }

  // ------------------------------------------------------------- COD

  Future<void> alihkanKeCod(String? alasan) async {
    sedangMemprosesAksi = true;
    _kabari();
    _hentikanPolling();

    try {
      final hasil = await _alihkan(pesananId, alasan);

      if (_dibuang) return;
      sedangMemprosesAksi = false;
      _kabari();

      switch (hasil) {
        case Sukses(:final data):
          saatKonfirmasiCod(data);
        case Gagal(:final pesan):
          saatPesan(PesanAksi(pesan, JenisPesanAksi.galat));
      }
    } catch (e) {
      if (!_dibuang) {
        sedangMemprosesAksi = false;
        _kabari();
        saatPesan(
          PesanAksi('Gagal mengganti ke COD: $e', JenisPesanAksi.galat),
        );
      }
    }
  }

  // ----------------------------------------------------------- batal

  Future<void> batalkanPesanan() async {
    sedangMemprosesAksi = true;
    _kabari();
    _hentikanPolling();

    try {
      final hasil = await _batalkan(pesananId);

      if (_dibuang) return;
      sedangMemprosesAksi = false;
      _kabari();

      switch (hasil) {
        case Sukses():
          saatPesan(
            PesanAksi(
              'Pesanan $nomorPesanan berhasil dibatalkan.',
              JenisPesanAksi.sukses,
            ),
          );
          await Future.delayed(const Duration(milliseconds: 500));
          if (!_dibuang) saatDibatalkan();
        case Gagal(:final pesan):
          saatPesan(PesanAksi(pesan, JenisPesanAksi.galat));
      }
    } catch (e) {
      if (!_dibuang) {
        sedangMemprosesAksi = false;
        _kabari();
        saatPesan(
          PesanAksi('Gagal membatalkan pesanan: $e', JenisPesanAksi.galat),
        );
      }
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    _timerPolling?.cancel();
    super.dispose();
  }
}
