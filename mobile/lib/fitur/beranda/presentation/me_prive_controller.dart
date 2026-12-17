import 'package:flutter/foundation.dart';

import '../domain/aturan_beranda.dart';

/// State kartu pendaftaran ME Privé: memuat -> berhasil -> kembali normal.
class MePriveController extends ChangeNotifier {
  /// Lama centang berhasil tampil sebelum tombol melebar kembali.
  static const Duration lamaBerhasil = Duration(milliseconds: 2400);

  bool memuat = false;
  bool berhasil = false;
  bool _dibuang = false;

  void _beritahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }

  /// Proses pendaftaran. [jedaCelebrate] = lama spinner (sudah diskalakan
  /// motion). Callback UI: [emailTidakValid], [mulaiProses], [setelahBerhasil].
  Future<void> daftar(
    String emailMentah, {
    required Duration jedaCelebrate,
    VoidCallback? emailTidakValid,
    VoidCallback? mulaiProses,
    VoidCallback? setelahBerhasil,
  }) async {
    if (memuat || berhasil) return;
    if (!AturanBeranda.emailValid(emailMentah)) {
      emailTidakValid?.call();
      return;
    }
    mulaiProses?.call();
    memuat = true;
    _beritahu();
    await Future.delayed(jedaCelebrate);
    if (_dibuang) return;
    memuat = false;
    berhasil = true;
    _beritahu();
    setelahBerhasil?.call();
    await Future.delayed(lamaBerhasil);
    if (!_dibuang) {
      berhasil = false;
      _beritahu();
    }
  }
}
