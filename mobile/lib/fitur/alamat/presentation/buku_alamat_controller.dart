import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/alamat.dart';
import '../domain/alamat_repository.dart';
import '../domain/aturan_alamat.dart';
import '../domain/usecases/kelola_alamat.dart';

/// Status layar Buku Alamat. Meneruskan perubahan daftar/pemuatan dari repositori.
class BukuAlamatController extends ChangeNotifier {
  final AlamatRepository _repo;
  final JadikanAlamatUtama _utama;
  final HapusAlamat _hapus;

  BukuAlamatController({
    required AlamatRepository repo,
    required JadikanAlamatUtama utama,
    required HapusAlamat hapus,
  }) : _repo = repo,
       _utama = utama,
       _hapus = hapus {
    _repo.daftar.addListener(_teruskan);
    _repo.sedangMemuat.addListener(_teruskan);
  }

  String filter = 'Semua';
  bool _dibuang = false;

  void _teruskan() {
    if (!_dibuang) notifyListeners();
  }

  List<Alamat> get daftar => _repo.daftar.value;
  List<Alamat> get terfilter => AturanAlamat.saring(daftar, filter);
  bool get sedangMemuat => _repo.sedangMemuat.value;

  Future<void> muat() => _repo.muat();

  void pilihFilter(String f) {
    filter = f;
    _teruskan();
  }

  /// Pesan bila alamat tak boleh dihapus (null = boleh).
  String? penghalangHapus(Alamat a) =>
      AturanAlamat.penghalangHapus(a, daftar.length);

  Future<Hasil<void>> jadikanUtama(Alamat a) => _utama(a);

  Future<Hasil<void>> hapus(Alamat a) => _hapus(a);

  @override
  void dispose() {
    _dibuang = true;
    _repo.daftar.removeListener(_teruskan);
    _repo.sedangMemuat.removeListener(_teruskan);
    super.dispose();
  }
}
