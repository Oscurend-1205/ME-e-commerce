import 'package:flutter/foundation.dart';

/// Penanda "saldo ME Pay mungkin berubah" (top up berhasil, checkout dengan ME Pay,
/// push dari server). Kartu saldo di profil mendengarkan ini dan memuat ulang.
class SinyalMePay {
  SinyalMePay._();

  static final ValueNotifier<int> saldoBerubah = ValueNotifier<int>(0);

  static void beritahu() => saldoBerubah.value++;
}
