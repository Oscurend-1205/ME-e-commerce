import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/sesi_pengguna.dart';
import '../domain/usecases/daftar_akun.dart';
import '../domain/usecases/masuk_dengan_email.dart';
import '../domain/usecases/masuk_dengan_google.dart';

/// Status layar masuk & daftar (tanpa setState, tanpa akses API langsung).
class AuthController extends ChangeNotifier {
  final MasukDenganEmail _masuk;
  final DaftarAkun _daftar;
  final MasukDenganGoogle _google;
  final void Function(SesiPengguna sesi) _simpanSesi;
  final Future<void> Function() _sinkronkanTas;

  AuthController({
    required MasukDenganEmail masuk,
    required DaftarAkun daftar,
    required MasukDenganGoogle google,
    required void Function(SesiPengguna sesi) simpanSesi,
    required Future<void> Function() sinkronkanTas,
  }) : _masuk = masuk,
       _daftar = daftar,
       _google = google,
       _simpanSesi = simpanSesi,
       _sinkronkanTas = sinkronkanTas;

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

  Future<Hasil<HasilAutentikasi>> _jalankan(
    Future<Hasil<HasilAutentikasi>> Function() aksi, {
    required bool sinkronTas,
  }) async {
    sedangMemproses = true;
    _kabari();
    final hasil = await aksi();
    if (hasil case Sukses(:final data)) {
      _simpanSesi(data.sesi);
      if (sinkronTas) _sinkronkanTas();
    }
    sedangMemproses = false;
    _kabari();
    return hasil;
  }

  Future<Hasil<HasilAutentikasi>> masuk(String email, String password) =>
      _jalankan(
        () => _masuk(email: email, password: password),
        sinkronTas: true,
      );

  /// Pendaftaran tidak menyinkronkan tas (perilaku asli dipertahankan).
  Future<Hasil<HasilAutentikasi>> daftar({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
  }) => _jalankan(
    () => _daftar(nama: nama, email: email, password: password, noTelp: noTelp),
    sinkronTas: false,
  );

  Future<Hasil<HasilAutentikasi>> denganGoogle({required String label}) =>
      _jalankan(() => _google(label: label), sinkronTas: true);

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
