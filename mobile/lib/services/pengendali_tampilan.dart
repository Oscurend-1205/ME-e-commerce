import 'package:flutter/foundation.dart';

/// Pengendali reaktif berbasis [ChangeNotifier] untuk menggantikan `setState`
/// pada widget yang membutuhkan lifecycle [State] (controller, ticker, dll.).
class PengendaliTampilan extends ChangeNotifier {
  bool _sudahDispose = false;

  /// Jalankan perubahan state [aksi] lalu beri tahu listener jika masih aktif.
  void perbarui([VoidCallback? aksi]) {
    aksi?.call();
    if (!_sudahDispose) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sudahDispose = true;
    super.dispose();
  }
}
