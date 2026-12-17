import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../domain/aturan_chat.dart';
import '../domain/chat_repository.dart';
import '../domain/usecases/kelola_teman.dart';

/// Status layar Tambah teman: cari lewat ID profil lalu kirim/terima permintaan.
class TambahTemanController extends ChangeNotifier {
  final ChatRepository _repo;
  final CariProfilChat _cari;
  final AksiPermintaanTeman _aksi;

  TambahTemanController({
    required ChatRepository repo,
    CariProfilChat? cari,
    AksiPermintaanTeman? aksi,
  }) : _repo = repo,
       _cari = cari ?? CariProfilChat(repo),
       _aksi = aksi ?? AksiPermintaanTeman(repo);

  ProfilChat? hasil;
  String? galat;
  bool mencari = false;
  bool mengirim = false;
  bool _dibuang = false;

  ({String label, bool aktif}) get tombol =>
      AturanChat.tombolPermintaan(hasil?.status);

  void mulai() {
    _repo.muatProfilSaya();
  }

  void _beri() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> cari(String kode) async {
    mencari = true;
    galat = null;
    hasil = null;
    _beri();
    final respon = await _cari(kode);
    if (_dibuang) return;
    mencari = false;
    switch (respon) {
      case Sukses(:final data):
        hasil = data;
      case Gagal(:final pesan):
        galat = pesan;
    }
    _beri();
  }

  /// Terima/kirim permintaan untuk [hasil]; null bila belum ada hasil.
  Future<Hasil<String>?> aksi() async {
    final profil = hasil;
    if (profil == null) return null;
    mengirim = true;
    _beri();
    final respon = await _aksi(profil);
    if (_dibuang) return respon;
    mengirim = false;
    _beri();
    return respon;
  }

  /// Segarkan ringkasan badge (tanpa menunggu).
  void periksaRingkasan() {
    _repo.periksaRingkasan();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
