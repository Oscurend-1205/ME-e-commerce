import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layanan_api.dart';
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

  static final ValueNotifier<String?> peristiwaKetukan =
      ValueNotifier<String?>(null);

  static Future<void> inisialisasi() async {
    if (_sudahInisialisasi) return;
    _sudahInisialisasi = true;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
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

    StatePengguna.isLoggedInNotifier.addListener(_sinkronkanListenerAuth);
    StatePengguna.tokenNotifier.addListener(_sinkronkanListenerAuth);
    _sinkronkanListenerAuth();
  }

  static void _sinkronkanListenerAuth() {
    if (StatePengguna.isLoggedInNotifier.value &&
        StatePengguna.tokenNotifier.value?.isNotEmpty == true) {
      _mulaiPolling();
      periksaSekarang();
    } else {
      berhenti();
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
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Notifikasi perubahan status pesanan ME',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: 'pesanan',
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
