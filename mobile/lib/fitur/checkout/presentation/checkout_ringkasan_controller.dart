import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import '../domain/promo_dipakai.dart';
import '../domain/usecases/cek_kode_promo.dart';
import '../domain/usecases/muat_ringkasan_checkout.dart';

/// State layar review pesanan (langkah 1 checkout).
class CheckoutRingkasanController extends ChangeNotifier {
  final MuatRingkasanCheckout _muat;
  final CekKodePromo? _cekPromo;
  final List<int> itemTerpilihIds;

  CheckoutRingkasanController({
    required MuatRingkasanCheckout muat,
    required this.itemTerpilihIds,
    CekKodePromo? cekPromo,
  }) : _muat = muat,
       _cekPromo = cekPromo;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  DataKeranjang? data;
  List<Kurir> kurir = const [];
  List<MetodePembayaran> metode = const [];

  bool _sudahDispose = false;

  int biayaPenanganan = 0;

  /// Kode promo yang sedang dipakai (null bila tidak ada).
  PromoDipakai? promo;
  bool sedangCekPromo = false;

  int get diskon => promo?.diskon ?? 0;

  /// Pengiriman dihitung di langkah berikutnya, jadi belum termasuk ongkir.
  int get total => (data?.subtotal ?? 0) - diskon + biayaPenanganan;
  int get jumlahItem => data?.items.fold<int>(0, (t, i) => t + i.jumlah) ?? 0;

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    _beritahu();

    switch (await _muat(itemTerpilihIds)) {
      case Sukses(data: final r):
        data = r.keranjang;
        biayaPenanganan = r.biayaPenanganan;
        if (r.kosong) {
          keadaan = KeadaanMuat.kosong;
        } else {
          kurir = r.kurir;
          metode = r.metode;
          keadaan = KeadaanMuat.berhasil;
          await _segarkanPromo();
        }
      case Gagal(:final pesan):
        pesanGalat = pesan;
        keadaan = KeadaanMuat.galat;
    }
    _beritahu();
  }

  /// Pasang kode promo. Mengembalikan pesan galat, atau null bila berhasil.
  Future<String?> pasangPromo(String kode) async {
    final cek = _cekPromo;
    if (cek == null) return 'Kode promo belum tersedia.';
    sedangCekPromo = true;
    _beritahu();
    final hasil = await cek(kode, itemTerpilihIds);
    sedangCekPromo = false;
    String? galat;
    switch (hasil) {
      case Sukses(:final data):
        promo = data;
      case Gagal(:final pesan):
        galat = pesan;
    }
    _beritahu();
    return galat;
  }

  void lepasPromo() {
    promo = null;
    _beritahu();
  }

  /// Hitung ulang potongan (isi tas bisa berubah); lepas bila tak berlaku lagi.
  Future<void> _segarkanPromo() async {
    final kode = promo?.kode;
    final cek = _cekPromo;
    if (kode == null || cek == null) return;
    switch (await cek(kode, itemTerpilihIds)) {
      case Sukses(:final data):
        promo = data;
      case Gagal():
        promo = null;
    }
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
