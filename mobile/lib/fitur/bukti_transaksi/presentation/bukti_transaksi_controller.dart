import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../domain/usecases/ambil_bukti_pesanan.dart';
import '../domain/usecases/ambil_daftar_bukti.dart';

/// Pengendali status layar bukti transaksi (tanpa setState di widget).
class BuktiTransaksiController extends ChangeNotifier {
  final AmbilBuktiPesanan _ambilBukti;
  final AmbilDaftarBukti _ambilDaftar;

  /// Pesanan awal (mode satu pesanan) atau null (mode daftar).
  final Pesanan? _awal;

  BuktiTransaksiController({
    required AmbilBuktiPesanan ambilBukti,
    required AmbilDaftarBukti ambilDaftar,
    Pesanan? pesanan,
  }) : _ambilBukti = ambilBukti,
       _ambilDaftar = ambilDaftar,
       _awal = pesanan,
       pesanan = pesanan;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  Pesanan? pesanan;
  List<Pesanan> daftar = const [];

  bool get modeSatu => _awal != null;
  bool _sudahDispose = false;

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    _beritahu();

    if (modeSatu) {
      pesanan = await _ambilBukti(_awal!);
      keadaan = KeadaanMuat.berhasil;
      _beritahu();
      return;
    }

    switch (await _ambilDaftar()) {
      case Sukses(:final data):
        daftar = data;
        keadaan = data.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      case Gagal(:final pesan):
        pesanGalat = pesan;
        keadaan = KeadaanMuat.galat;
    }
    _beritahu();
  }

  void _beritahu() {
    if (!_sudahDispose) notifyListeners();
  }

  @override
  void dispose() {
    _sudahDispose = true;
    super.dispose();
  }
}
