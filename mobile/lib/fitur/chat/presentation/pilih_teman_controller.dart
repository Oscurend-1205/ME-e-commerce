import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../domain/aturan_chat.dart';
import '../domain/chat_repository.dart';
import '../domain/usecases/simpan_grup.dart';

/// Status layar pilih teman: buat grup baru atau tambah anggota ke grup.
class PilihTemanController extends ChangeNotifier {
  final List<ProfilChat> teman;
  final int? grupId;
  final Set<int> sudahAnggota;
  final SimpanGrup _simpan;

  PilihTemanController({
    required ChatRepository repo,
    required this.teman,
    this.grupId,
    this.sudahAnggota = const {},
    SimpanGrup? simpan,
  }) : _simpan = simpan ?? SimpanGrup(repo);

  final Set<int> dipilih = {};
  bool menyimpan = false;
  bool _dibuang = false;

  bool get modeTambah => grupId != null;

  List<ProfilChat> get pilihan =>
      teman.where((t) => !sudahAnggota.contains(t.id)).toList();

  void _beri() {
    if (!_dibuang) notifyListeners();
  }

  void ganti(int id) {
    dipilih.contains(id) ? dipilih.remove(id) : dipilih.add(id);
    _beri();
  }

  /// Galat validasi (null = boleh disimpan).
  String? validasi(String nama) => AturanChat.galatFormGrup(
    modeTambah: modeTambah,
    nama: nama,
    jumlahDipilih: dipilih.length,
  );

  Future<Hasil<PercakapanChat>> simpan(String nama) async {
    menyimpan = true;
    _beri();
    final hasil = await _simpan(
      nama: nama.trim(),
      anggotaIds: dipilih.toList(),
      grupId: grupId,
    );
    if (_dibuang) return hasil;
    menyimpan = false;
    _beri();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
