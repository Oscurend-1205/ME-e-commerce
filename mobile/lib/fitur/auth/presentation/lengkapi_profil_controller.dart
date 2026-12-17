import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/sesi_pengguna.dart';
import '../domain/usecases/lengkapi_profil.dart';

/// Status layar lengkapi profil setelah masuk pertama dengan Google.
class LengkapiProfilController extends ChangeNotifier {
  final LengkapiProfil _lengkapi;
  final SesiPengguna _sesi;
  final void Function(SesiPengguna sesi) _simpanSesi;

  LengkapiProfilController({
    required LengkapiProfil lengkapi,
    required SesiPengguna sesi,
    required void Function(SesiPengguna sesi) simpanSesi,
  }) : _lengkapi = lengkapi,
       _sesi = sesi,
       _simpanSesi = simpanSesi;

  bool sedangMemproses = false;
  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<Hasil<SesiPengguna>> simpan({
    required String nama,
    required String noTelp,
  }) async {
    sedangMemproses = true;
    _kabari();
    final hasil = await _lengkapi(_sesi, nama: nama, noTelp: noTelp);
    if (hasil case Sukses(:final data)) _simpanSesi(data);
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
