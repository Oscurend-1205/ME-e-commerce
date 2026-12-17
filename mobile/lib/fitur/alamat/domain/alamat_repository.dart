import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/alamat.dart';

/// Kontrak sumber data buku alamat. Domain hanya bergantung pada ini.
abstract class AlamatRepository {
  /// Daftar alamat terkini (dipakai bersama Akun dan Checkout).
  ValueListenable<List<Alamat>> get daftar;

  ValueListenable<bool> get sedangMemuat;

  Future<void> muat();

  /// Simpan baru, atau perbarui bila alamat sudah punya `serverId`.
  Future<Hasil<Alamat>> simpan(Alamat alamat);

  Future<Hasil<void>> jadikanUtama(Alamat alamat);

  Future<Hasil<void>> hapus(Alamat alamat);
}
