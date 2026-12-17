import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/aturan_retur.dart';
import '../domain/usecases/ajukan_retur.dart';

/// Status layar pengajuan retur (tanpa setState, tanpa akses API langsung).
class ReturController extends ChangeNotifier {
  final int pesananId;
  final AjukanRetur _ajukan;

  ReturController({required this.pesananId, required AjukanRetur ajukan})
    : _ajukan = ajukan;

  String? alasan;
  bool sedangMengirim = false;

  /// Galat validasi dari server per kolom.
  Map<String, String> galatServer = const {};

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  void pilihAlasan(String? v) {
    alasan = v;
    _kabari();
  }

  void bersihkanGalat() {
    galatServer = const {};
    _kabari();
  }

  /// Form harus sudah lolos validasi lokal. Sukses berisi pesan server;
  /// pada Gagal, `galatServer` terisi bila server mengirim galat per kolom.
  Future<Hasil<String>> kirim({
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  }) async {
    sedangMengirim = true;
    _kabari();
    final hasil = await _ajukan(
      pesananId: pesananId,
      alasan: alasan!,
      keterangan: keterangan,
      namaBank: namaBank,
      nomorRekening: nomorRekening,
      namaPemilikRekening: namaPemilikRekening,
    );
    sedangMengirim = false;
    if (hasil case Gagal(:final errors)) {
      galatServer = AturanRetur.petakanGalat(errors);
    }
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
