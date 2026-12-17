import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/aturan_profil.dart';
import '../domain/usecases/hapus_akun.dart';

/// Status dialog konfirmasi hapus akun. Dialog tetap terbuka bila server
/// menolak (password salah / pesanan berjalan): pesannya ada di [pesanGalat].
class HapusAkunController extends ChangeNotifier {
  final HapusAkun _hapus;

  HapusAkunController(this._hapus);

  bool sedangMemproses = false;
  String? pesanGalat;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// true bila akun terhapus (dialog boleh ditutup dengan hasil sukses).
  Future<bool> hapus(String password) async {
    if (!AturanProfil.passwordTerisi(password)) {
      sedangMemproses = false;
      pesanGalat = AturanProfil.pesanPasswordWajib;
      _kabari();
      return false;
    }
    sedangMemproses = true;
    pesanGalat = null;
    _kabari();

    final hasil = await _hapus(password);
    if (_dibuang) return false;
    switch (hasil) {
      case Sukses():
        return true;
      case Gagal(:final pesan):
        sedangMemproses = false;
        pesanGalat = pesan;
        _kabari();
        return false;
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
