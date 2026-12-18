import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layanan_api.dart';
import 'state_chat.dart';
import 'state_notifikasi.dart';
import 'state_pengguna.dart';

class LayananNotifikasi {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static Timer? _timer;
  static bool _sudahInisialisasi = false;
  static bool _sedangMemeriksa = false;

  static const String _channelId = 'status_pesanan_me';
  static const String _channelName = 'Status Pesanan';
  static const String _kStatusPesanan = 'notifikasi_status_pesanan';
  static const String _channelChatId = 'chat_me';
  static const String _channelChatName = 'Chat & Teman';

  /// Ikon kecil notifikasi: siluet putih "ME" di `res/drawable`.
  static const String _ikonKecil = 'ic_stat_me';

  /// Logo aplikasi ME yang tampil sebagai large icon notifikasi.
  static const AndroidBitmap<Object> _ikonBesar = DrawableResourceAndroidBitmap(
    'logo_notifikasi',
  );

  static final ValueNotifier<String?> peristiwaKetukan = ValueNotifier<String?>(
    null,
  );

  static Future<void> inisialisasi() async {
    if (_sudahInisialisasi) return;
    _sudahInisialisasi = true;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings(_ikonKecil),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        peristiwaKetukan.value = response.payload ?? 'pesanan';
      },
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Notifikasi perubahan status pesanan ME',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelChatId,
            _channelChatName,
            description: 'Pesan baru dan permintaan pertemanan di ME',
            importance: Importance.high,
          ),
        );

    StatePengguna.isLoggedInNotifier.addListener(_sinkronkanListenerAuth);
    StatePengguna.tokenNotifier.addListener(_sinkronkanListenerAuth);
    _sinkronkanListenerAuth();
    await StateNotifikasi.inisialisasi();
  }

  static void _sinkronkanListenerAuth() {
    if (StatePengguna.isLoggedInNotifier.value &&
        StatePengguna.tokenNotifier.value?.isNotEmpty == true) {
      // Muat ulang riwayat notifikasi sesuai pelanggan yang sedang masuk, agar
      // riwayat tetap tampil setelah login (bukan hanya saat cold start).
      unawaited(StateNotifikasi.inisialisasi());
      _mulaiPolling();
      periksaSekarang();
    } else {
      berhenti();
      StateNotifikasi.bersihkanSesuaiPengguna();
    }
  }

  static void _mulaiPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      periksaSekarang();
    });
  }

  static Future<void> periksaSekarang() async {
    if (_sedangMemeriksa ||
        !StatePengguna.isLoggedInNotifier.value ||
        StatePengguna.tokenNotifier.value?.isNotEmpty != true) {
      return;
    }

    _sedangMemeriksa = true;
    // Badge & notifikasi chat ikut polling yang sama
    StateChat.periksa();
    try {
      final respon = await LayananApi.ambilRiwayatPesanan();
      if (!respon.berhasil || respon.data is! List) return;

      final prefs = await SharedPreferences.getInstance();
      final sebelumnyaJson = prefs.getString(_kStatusPesanan);
      final Map<String, String> sebelumnya = sebelumnyaJson == null
          ? <String, String>{}
          : Map<String, String>.from(jsonDecode(sebelumnyaJson));

      final Map<String, String> sekarang = <String, String>{};
      for (final item in respon.data as List) {
        if (item is! Map<String, dynamic>) continue;
        final nomor = item['nomor_pesanan']?.toString();
        final status = item['status']?.toString();
        if (nomor == null || status == null) continue;
        sekarang[nomor] = status;
      }

      for (final entry in sekarang.entries) {
        final statusLama = sebelumnya[entry.key];
        if (statusLama != null && statusLama != entry.value) {
          await _tampilkan(entry.key, entry.value);
        }
      }

      await prefs.setString(_kStatusPesanan, jsonEncode(sekarang));
    } finally {
      _sedangMemeriksa = false;
    }
  }

  static Future<void> _tampilkan(String nomorPesanan, String status) async {
    final judul = 'Pesanan #$nomorPesanan';
    final pesan = 'Status terbaru: ${_labelStatus(status)}';
    final notificationId = nomorPesanan.hashCode & 0x7fffffff;

    await _plugin.show(
      id: notificationId,
      title: judul,
      body: pesan,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Notifikasi perubahan status pesanan ME',
          importance: Importance.high,
          priority: Priority.high,
          icon: _ikonKecil,
          largeIcon: _ikonBesar,
          category: AndroidNotificationCategory.status,
          styleInformation: BigTextStyleInformation(pesan),
        ),
      ),
      payload: 'pesanan',
    );

    // Simpan juga ke riwayat pusat notifikasi (selain chat).
    await StateNotifikasi.tambah(
      ItemNotifikasi(
        id: 'pesanan-$nomorPesanan-$status-${DateTime.now().millisecondsSinceEpoch}',
        judul: judul,
        pesan: pesan,
        tipe: TipeNotifikasi.pesanan,
        waktu: DateTime.now(),
        nomorPesanan: nomorPesanan,
      ),
    );
  }

  /// Notifikasi lokal untuk pesan chat / permintaan pertemanan.
  static Future<void> tampilkanChat({
    required int id,
    required String judul,
    required String isi,
  }) async {
    if (!_sudahInisialisasi) return;
    await _plugin.show(
      id: id & 0x7fffffff,
      title: judul,
      body: isi,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelChatId,
          _channelChatName,
          channelDescription: 'Pesan baru dan permintaan pertemanan di ME',
          importance: Importance.high,
          priority: Priority.high,
          icon: _ikonKecil,
          largeIcon: _ikonBesar,
          category: AndroidNotificationCategory.message,
          styleInformation: BigTextStyleInformation(isi),
        ),
      ),
      payload: 'chat',
    );
  }

  static String _labelStatus(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu_verifikasi':
        return 'menunggu verifikasi';
      case 'menunggu_pembayaran':
        return 'menunggu pembayaran';
      case 'menunggu_konfirmasi':
        return 'menunggu konfirmasi';
      case 'dibayar':
        return 'dibayar';
      case 'diproses':
        return 'sedang diproses';
      case 'dikirim':
        return 'sedang dikirim';
      case 'selesai':
        return 'pesanan selesai';
      case 'dibatalkan':
        return 'pesanan dibatalkan';
      default:
        return status;
    }
  }

  static void berhenti() {
    _timer?.cancel();
    _timer = null;
  }
}
