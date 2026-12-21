import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../fitur/me_pay/domain/sinyal_me_pay.dart';
import 'layanan_api.dart';
import 'layanan_notifikasi.dart';
import 'state_chat.dart';
import 'state_pengguna.dart';

/// Push notification (FCM) agar chat & permintaan teman sampai walau aplikasi
/// ditutup. Aman dipakai tanpa konfigurasi Firebase: bila `google-services.json`
/// belum dipasang, inisialisasi gagal diam-diam dan polling tetap berjalan.
class LayananFcm {
  LayananFcm._();

  static bool _siap = false;
  static String? _tokenTerdaftar;

  static bool get siap => _siap;

  /// Bertambah setiap ada push perubahan pesanan; halaman pesanan mendengarkan ini.
  static final ValueNotifier<int> sinyalPesanan = ValueNotifier<int>(0);

  static Future<void> inisialisasi() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('FCM nonaktif (Firebase belum dikonfigurasi): $e');
      return;
    }

    try {
      final pesan = FirebaseMessaging.instance;
      await pesan.requestPermission();
      _siap = true;

      // Notifikasi di foreground sudah ditangani polling + notifikasi lokal.
      // Di sini hanya menangani ketukan notifikasi push.
      FirebaseMessaging.onMessageOpenedApp.listen(_saatDiketuk);
      // Push saat aplikasi terbuka: segarkan layar pesanan seketika.
      FirebaseMessaging.onMessage.listen((pesan) {
        if (pesan.data['tipe'] == 'pesanan') {
          sinyalPesanan.value++;
          LayananNotifikasi.periksaSekarang();
        }
        // Chat & permintaan teman: sistem tidak menampilkan push saat aplikasi
        // terbuka, jadi periksa seketika agar notifikasi lokal langsung muncul.
        if (pesan.data['tipe'] == 'chat' || pesan.data['tipe'] == 'teman') {
          StateChat.periksa();
        }
        if (pesan.data['tipe'] == 'me_pay') {
          SinyalMePay.beritahu();
          LayananNotifikasi.periksaSekarang();
        }
      });
      final awal = await pesan.getInitialMessage();
      if (awal != null) _saatDiketuk(awal);

      // Token klasik dipilih sengaja: cocok dengan FCM HTTP v1 di backend.
      // ignore: deprecated_member_use
      pesan.onTokenRefresh.listen((_) => _selaraskan());
      StatePengguna.isLoggedInNotifier.addListener(_selaraskan);
      StatePengguna.tokenNotifier.addListener(_selaraskan);
      _selaraskan();
    } catch (e) {
      _siap = false;
      debugPrint('FCM gagal diinisialisasi: $e');
    }
  }

  static void _saatDiketuk(RemoteMessage pesan) {
    final tipe = pesan.data['tipe'];
    if (tipe == 'chat' || tipe == 'teman') {
      LayananNotifikasi.peristiwaKetukan.value = 'chat';
    } else if (tipe == 'pesanan') {
      LayananNotifikasi.peristiwaKetukan.value = 'pesanan';
    }
  }

  /// Daftarkan token perangkat ke akun yang sedang login.
  static Future<void> _selaraskan() async {
    if (!_siap) return;
    final sesi = StatePengguna.tokenNotifier.value;
    if (!StatePengguna.isLoggedInNotifier.value ||
        sesi == null ||
        sesi.isEmpty) {
      return;
    }
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token == _tokenTerdaftar) return;
      final respon = await LayananApi.daftarPerangkatFcm(token);
      if (respon.berhasil) _tokenTerdaftar = token;
    } catch (e) {
      debugPrint('FCM gagal mendaftarkan token: $e');
    }
  }

  /// Dipanggil saat logout, sebelum sesi dikosongkan: perangkat ini berhenti
  /// menerima push akun lama.
  static Future<void> lepas(String? tokenSesi) async {
    final token = _tokenTerdaftar;
    _tokenTerdaftar = null;
    if (!_siap || token == null || tokenSesi == null || tokenSesi.isEmpty)
      return;
    try {
      await LayananApi.lepasPerangkatFcm(token, tokenSesi);
    } catch (_) {}
  }
}
