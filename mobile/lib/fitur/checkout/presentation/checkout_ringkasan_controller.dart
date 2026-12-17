import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import '../domain/usecases/muat_ringkasan_checkout.dart';

/// State layar review pesanan (langkah 1 checkout).
class CheckoutRingkasanController extends ChangeNotifier {
  final MuatRingkasanCheckout _muat;
  final List<int> itemTerpilihIds;

  CheckoutRingkasanController({
    required MuatRingkasanCheckout muat,
    required this.itemTerpilihIds,
  }) : _muat = muat;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  DataKeranjang? data;
  List<Kurir> kurir = const [];
  List<MetodePembayaran> metode = const [];

  bool _sudahDispose = false;

  int get total => data?.subtotal ?? 0;
  int get jumlahItem => data?.items.fold<int>(0, (t, i) => t + i.jumlah) ?? 0;

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    _beritahu();

    switch (await _muat(itemTerpilihIds)) {
      case Sukses(data: final r):
        data = r.keranjang;
        if (r.kosong) {
          keadaan = KeadaanMuat.kosong;
        } else {
          kurir = r.kurir;
          metode = r.metode;
          keadaan = KeadaanMuat.berhasil;
        }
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
