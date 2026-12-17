import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../domain/chat_repository.dart';
import '../domain/usecases/kelola_teman.dart';
import '../domain/usecases/muat_daftar_chat.dart';

/// Status layar Chat: daftar percakapan dan kontak teman.
class DaftarChatController extends ChangeNotifier {
  final ChatRepository _repo;
  final MuatDaftarChat _muat;
  final BukaPercakapanPribadi _bukaPribadi;
  final HapusTeman _hapusTeman;

  DaftarChatController({
    required ChatRepository repo,
    MuatDaftarChat? muat,
    BukaPercakapanPribadi? bukaPribadi,
    HapusTeman? hapusTeman,
  }) : _repo = repo,
       _muat = muat ?? MuatDaftarChat(repo),
       _bukaPribadi = bukaPribadi ?? BukaPercakapanPribadi(repo),
       _hapusTeman = hapusTeman ?? HapusTeman(repo);

  List<PercakapanChat> percakapan = [];
  List<ProfilChat> teman = [];
  bool memuat = true;
  String? galat;
  bool _dibuang = false;

  /// Mulai: dengarkan perubahan ringkasan, muat profil saya & daftar.
  void mulai() {
    _repo.versi.addListener(muatSemua);
    _repo.muatProfilSaya();
    muatSemua();
  }

  void _beri() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> muatSemua() async {
    final hasil = await _muat();
    if (_dibuang) return;
    memuat = false;
    final rPercakapan = hasil.percakapan;
    galat = rPercakapan is Gagal<List<PercakapanChat>>
        ? rPercakapan.pesan
        : null;
    if (rPercakapan is Sukses<List<PercakapanChat>>) {
      percakapan = rPercakapan.data;
    }
    final rTeman = hasil.teman;
    if (rTeman is Sukses<List<ProfilChat>>) teman = rTeman.data;
    _beri();
  }

  Future<void> segarkan() async {
    await _repo.periksaRingkasan();
    await muatSemua();
  }

  Future<Hasil<PercakapanChat>> bukaPribadi(ProfilChat t) => _bukaPribadi(t);

  Future<Hasil<String>> hapusTeman(ProfilChat t) => _hapusTeman(t);

  @override
  void dispose() {
    _dibuang = true;
    _repo.versi.removeListener(muatSemua);
    super.dispose();
  }
}
