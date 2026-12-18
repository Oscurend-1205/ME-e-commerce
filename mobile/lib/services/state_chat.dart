import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat.dart';
import 'layanan_api.dart';
import 'layanan_notifikasi.dart';
import 'state_pengguna.dart';

/// State global fitur chat: badge (permintaan teman & pesan belum dibaca),
/// ID profil saya, dan notifikasi lokal untuk kejadian baru.
///
/// Diperbarui lewat polling [LayananNotifikasi] (setiap 10 detik saat login).
class StateChat {
  StateChat._();

  static final ValueNotifier<int> permintaanMasukNotifier = ValueNotifier<int>(
    0,
  );
  static final ValueNotifier<int> belumDibacaNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<ProfilChat?> profilSayaNotifier =
      ValueNotifier<ProfilChat?>(null);

  /// Naik setiap ada perubahan ringkasan, agar layar daftar ikut menyegarkan.
  static final ValueNotifier<int> versiNotifier = ValueNotifier<int>(0);

  /// Percakapan yang sedang dibuka (notifikasi pesannya tidak ditampilkan).
  static int? percakapanAktifId;

  static int get totalBadge =>
      permintaanMasukNotifier.value + belumDibacaNotifier.value;

  static bool _sedangMemeriksa = false;

  static String get _kunciPermintaan =>
      'chat_notif_permintaan_${StatePengguna.pelangganIdNotifier.value ?? 0}';
  static String get _kunciPesan =>
      'chat_notif_pesan_${StatePengguna.pelangganIdNotifier.value ?? 0}';

  static Future<ProfilChat?> muatProfilSaya() async {
    if (profilSayaNotifier.value != null) return profilSayaNotifier.value;
    final respon = await LayananApi.ambilProfilChat();
    if (respon.berhasil && respon.data is Map) {
      profilSayaNotifier.value = ProfilChat.fromJson(
        Map<String, dynamic>.from(respon.data as Map),
      );
    }
    return profilSayaNotifier.value;
  }

  static Future<void> periksa({bool tampilkanNotifikasi = true}) async {
    if (_sedangMemeriksa || !StatePengguna.isLoggedInNotifier.value) return;
    _sedangMemeriksa = true;
    try {
      final respon = await LayananApi.ambilRingkasanChat();
      if (!respon.berhasil || respon.data is! Map) return;
      final data = Map<String, dynamic>.from(respon.data as Map);

      final permintaan = (data['permintaan_masuk'] as num?)?.toInt() ?? 0;
      final belumDibaca = (data['belum_dibaca'] as num?)?.toInt() ?? 0;
      final berubah =
          permintaan != permintaanMasukNotifier.value ||
          belumDibaca != belumDibacaNotifier.value;
      permintaanMasukNotifier.value = permintaan;
      belumDibacaNotifier.value = belumDibaca;
      if (berubah) versiNotifier.value++;

      await _notifikasiKejadianBaru(data, tampilkanNotifikasi);
    } catch (_) {
      // Polling berikutnya akan mencoba lagi.
    } finally {
      _sedangMemeriksa = false;
    }
  }

  static Future<void> _notifikasiKejadianBaru(
    Map<String, dynamic> data,
    bool tampilkan,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final permintaan = data['permintaan_terbaru'];
    if (permintaan is Map) {
      final id = (permintaan['id'] as num?)?.toInt() ?? 0;
      final waktu = permintaan['dikirim_pada']?.toString() ?? '';
      final penanda = '$id|$waktu';
      final sebelumnya = prefs.getString(_kunciPermintaan);
      if (sebelumnya != penanda) {
        await prefs.setString(_kunciPermintaan, penanda);
        // Penanda pertama kali hanya disimpan, tidak dinotifikasi
        if (sebelumnya != null && tampilkan) {
          await LayananNotifikasi.tampilkanChat(
            id: 900000 + id,
            judul: 'Permintaan pertemanan',
            isi:
                '${permintaan['pengirim_nama'] ?? 'Seseorang'} ingin berteman dengan Anda. Ketuk untuk menerima.',
          );
        }
      }
    }

    final pesan = data['pesan_terbaru'];
    if (pesan is Map) {
      final id = (pesan['id'] as num?)?.toInt() ?? 0;
      final percakapanId = (pesan['percakapan_id'] as num?)?.toInt();
      final sebelumnya = prefs.getInt(_kunciPesan);
      if (sebelumnya == null || id > sebelumnya) {
        await prefs.setInt(_kunciPesan, id);
        if (sebelumnya != null &&
            tampilkan &&
            percakapanId != percakapanAktifId) {
          await LayananNotifikasi.tampilkanChat(
            id: 800000 + (percakapanId ?? 0),
            judul: pesan['pengirim_nama']?.toString() ?? 'Pesan baru',
            isi: pesan['isi']?.toString() ?? '',
          );
        }
      }
    }
  }

  static void reset() {
    permintaanMasukNotifier.value = 0;
    belumDibacaNotifier.value = 0;
    profilSayaNotifier.value = null;
    percakapanAktifId = null;
  }
}
