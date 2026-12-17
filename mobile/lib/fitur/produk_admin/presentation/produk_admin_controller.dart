import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/produk.dart';
import '../domain/usecases/hapus_produk.dart';
import '../domain/usecases/muat_daftar_produk.dart';

/// Status layar Kelola Produk (tanpa setState, tanpa akses API langsung).
class ProdukAdminController extends ChangeNotifier {
  final MuatDaftarProduk _muat;
  final HapusProduk _hapus;

  ProdukAdminController({
    required MuatDaftarProduk muat,
    required HapusProduk hapus,
  }) : _muat = muat,
       _hapus = hapus;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  JenisGalat jenisGalat = JenisGalat.tidakDiketahui;
  String pesanGalat = '';
  List<Produk> daftarProduk = [];
  int? idSedangDiproses;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    _kabari();

    final hasil = await _muat();
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        daftarProduk = data;
        keadaan = data.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      case Gagal(:final pesan, :final kode):
        keadaan = KeadaanMuat.galat;
        jenisGalat = tentukanJenisGalat(kode);
        pesanGalat = pesan;
    }
    _kabari();
  }

  /// Menghapus [produk]; mengembalikan hasil agar UI menampilkan snackbar.
  Future<Hasil<void>> hapus(Produk produk) async {
    idSedangDiproses = produk.id;
    _kabari();
    final hasil = await _hapus(produk.id);
    idSedangDiproses = null;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
