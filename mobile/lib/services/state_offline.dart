import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'basis_data_lokal.dart';
import 'layanan_api.dart';

/// State global untuk memantau status konektivitas, cache offline,
/// dan sinkronisasi otomatis antrean mutasi ketika perangkat kembali online.
class StateOffline extends ChangeNotifier {
  bool _isOnline = true;
  bool _sedangSinkron = false;
  StreamSubscription<List<ConnectivityResult>>? _langganan;
  Timer? _pengulang;

  bool get isOnline => _isOnline;
  bool get sedangSinkron => _sedangSinkron;
  bool get dataDariCache => BasisDataLokal.dataDariCacheNotifier.value;
  int get jumlahAntrean => BasisDataLokal.jumlahAntreanNotifier.value;

  StateOffline() {
    BasisDataLokal.dataDariCacheNotifier.addListener(notifyListeners);
    BasisDataLokal.jumlahAntreanNotifier.addListener(notifyListeners);
  }

  /// Mulai memantau perubahan konektivitas (aman di web/test).
  Future<void> inisialisasi() async {
    try {
      final hasil = await Connectivity().checkConnectivity();
      _perbaruiStatus(hasil, sinkronJikaOnline: false);
      _langganan?.cancel();
      _langganan = Connectivity().onConnectivityChanged.listen((daftar) {
        _perbaruiStatus(daftar, sinkronJikaOnline: true);
      });
    } catch (e) {
      debugPrint('Connectivity tidak tersedia: $e');
    }

    // Buka basis data lebih dulu agar jumlah antrean terbaca, lalu kirim sisa
    // antrean dari sesi sebelumnya bila sudah online.
    await BasisDataLokal.ambilAntrean();
    if (_isOnline && jumlahAntrean > 0) sinkronkanSekarang();

    // Sinyal "online" dari OS belum menjamin server terjangkau (mis. Wi-Fi
    // tanpa internet), jadi coba kirim ulang berkala selama masih ada antrean.
    _pengulang?.cancel();
    _pengulang = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_isOnline && jumlahAntrean > 0) sinkronkanSekarang();
    });
  }

  void _perbaruiStatus(
    List<ConnectivityResult> hasil, {
    required bool sinkronJikaOnline,
  }) {
    final onlineSekarang = hasil.any((r) => r != ConnectivityResult.none);
    final baruOnline = !_isOnline && onlineSekarang;
    _isOnline = onlineSekarang;
    notifyListeners();

    if (sinkronJikaOnline &&
        (baruOnline || onlineSekarang) &&
        jumlahAntrean > 0) {
      sinkronkanSekarang();
    }
  }

  /// Sinkronkan seluruh antrean mutasi offline ke server.
  Future<int> sinkronkanSekarang() async {
    if (_sedangSinkron || !_isOnline) return 0;
    _sedangSinkron = true;
    notifyListeners();
    try {
      return await LayananApi.sinkronkanAntrean();
    } finally {
      _sedangSinkron = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _langganan?.cancel();
    _pengulang?.cancel();
    BasisDataLokal.dataDariCacheNotifier.removeListener(notifyListeners);
    BasisDataLokal.jumlahAntreanNotifier.removeListener(notifyListeners);
    super.dispose();
  }
}
