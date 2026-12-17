import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/usecases/reset_password.dart';

/// Status layar lupa password dua langkah (tanpa setState).
class LupaPasswordController extends ChangeNotifier {
  final KirimKodeReset _kirim;
  final GantiPasswordDenganKode _ganti;

  LupaPasswordController({
    required KirimKodeReset kirim,
    required GantiPasswordDenganKode ganti,
  }) : _kirim = kirim,
       _ganti = ganti;

  bool kodeTerkirim = false;
  bool sedangMemproses = false;
  bool lihatPassword = false;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  void alihkanLihatPassword() {
    lihatPassword = !lihatPassword;
    _kabari();
  }

  /// Kembali ke langkah email.
  void gantiEmail() {
    kodeTerkirim = false;
    _kabari();
  }

  /// Sukses berisi pesan server; langkah 2 terbuka bila berhasil.
  Future<Hasil<String>> kirimKode(String email) async {
    sedangMemproses = true;
    _kabari();
    final hasil = await _kirim(email);
    sedangMemproses = false;
    if (hasil is Sukses) kodeTerkirim = true;
    _kabari();
    return hasil;
  }

  Future<Hasil<String>> reset({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  }) async {
    sedangMemproses = true;
    _kabari();
    final hasil = await _ganti(
      email: email,
      kode: kode,
      password: password,
      konfirmasiPassword: konfirmasiPassword,
    );
    sedangMemproses = false;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
