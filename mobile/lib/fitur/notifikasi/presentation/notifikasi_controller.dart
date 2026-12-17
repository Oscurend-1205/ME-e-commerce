import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../services/state_notifikasi.dart' show ItemNotifikasi;
import '../domain/usecases/muat_permintaan_teman.dart';
import '../domain/usecases/terima_permintaan_teman.dart';
import '../domain/usecases/tolak_permintaan_teman.dart';

/// Status layar Notifikasi: permintaan pertemanan (server) + riwayat notifikasi
/// pesanan (state lokal, disuntik sebagai [ValueListenable]/closure).
class NotifikasiController extends ChangeNotifier {
  final MuatPermintaanTeman _muatPermintaan;
  final TerimaPermintaanTeman _terima;
  final TolakPermintaanTeman _tolak;

  /// Riwayat notifikasi pesanan (lokal).
  final ValueListenable<List<ItemNotifikasi>> daftarNotifikasi;
  final ValueListenable<int> jumlahBelumDibaca;

  /// Berubah ketika jumlah permintaan masuk berubah (memicu render ulang).
  final Listenable permintaanMasukBerubah;

  final Future<void> Function() _periksaChat;
  final Future<void> Function(String id) _tandaiDibaca;
  final Future<void> Function() _tandaiSemuaDibaca;

  NotifikasiController({
    required MuatPermintaanTeman muatPermintaan,
    required TerimaPermintaanTeman terima,
    required TolakPermintaanTeman tolak,
    required this.daftarNotifikasi,
    required this.jumlahBelumDibaca,
    required this.permintaanMasukBerubah,
    required Future<void> Function() periksaChat,
    required Future<void> Function(String id) tandaiDibaca,
    required Future<void> Function() tandaiSemuaDibaca,
  }) : _muatPermintaan = muatPermintaan,
       _terima = terima,
       _tolak = tolak,
       _periksaChat = periksaChat,
       _tandaiDibaca = tandaiDibaca,
       _tandaiSemuaDibaca = tandaiSemuaDibaca;

  bool memuat = true;
  List<PermintaanTeman> masuk = [];

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> mulai() => muatPermintaan();

  Future<void> muatPermintaan() async {
    final hasil = await _muatPermintaan();
    if (_dibuang) return;
    memuat = false;
    if (hasil case Sukses(:final data)) masuk = data;
    _kabari();
  }

  /// Menyegarkan penghitung chat lalu daftar permintaan.
  Future<void> segarkan() async {
    await _periksaChat();
    await muatPermintaan();
  }

  /// [saatPesan] dipanggil dengan pesan server sebelum daftar disegarkan.
  Future<void> prosesPermintaan(
    PermintaanTeman p, {
    required bool terima,
    required void Function(String pesan) saatPesan,
  }) async {
    final hasil = terima ? await _terima(p.id) : await _tolak(p.id);
    if (!_dibuang) {
      saatPesan(switch (hasil) {
        Sukses(:final data) => data,
        Gagal(:final pesan) => pesan,
      });
    }
    await segarkan();
  }

  void tandaiDibaca(String id) => _tandaiDibaca(id);

  void tandaiSemuaDibaca() => _tandaiSemuaDibaca();

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
