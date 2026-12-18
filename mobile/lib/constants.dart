import 'dart:io' show Socket;
import 'package:flutter/foundation.dart';

class Konstan {
  /// URL host kustom jika pengguna ingin mengganti IP host (misal IP Wi-Fi)
  static String? customHost;

  /// Deteksi koneksi otomatis:
  /// Jika dijalankan di HP fisik dengan ADB reverse aktif, otomatis arahkan ke 127.0.0.1:8000.
  static Future<void> inisialisasiJaringanOtomatis() async {
    // Build release memakai server produksi; probe ADB reverse hanya untuk debug.
    if (kReleaseMode) return;
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        customHost == null) {
      const envApi = String.fromEnvironment('API_URL');
      if (envApi.isEmpty) {
        try {
          final socket = await Socket.connect(
            '127.0.0.1',
            8000,
            timeout: const Duration(milliseconds: 600),
          );
          socket.destroy();
          customHost = 'http://127.0.0.1:8000';
        } catch (_) {}
      }
    }
  }

  static String _normalisasiHost(String value) {
    var host = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (!host.startsWith('http://') && !host.startsWith('https://')) {
      host = 'http://$host';
    }
    return host;
  }

  /// Alamat Load Balancer produksi (VPS 1). Dipakai build release bila
  /// `--dart-define=API_URL=...` tidak diberikan.
  static const String apiProduksi = 'https://seller-me-commerce.web.id/api';

  /// URL API terpusat (urutan prioritas):
  /// 1. customHost (diisi saat runtime).
  /// 2. `--dart-define=API_URL=...`.
  /// 3. Build release → [apiProduksi].
  /// 4. Debug: 10.0.2.2:8000 (emulator Android) / 127.0.0.1:8000 (lainnya).
  static String get baseUrl {
    if (customHost != null && customHost!.trim().isNotEmpty) {
      final host = _normalisasiHost(customHost!);
      return host.endsWith('/api') ? host : '$host/api';
    }
    const envApi = String.fromEnvironment('API_URL');
    if (envApi.isNotEmpty) {
      final host = envApi.trim().replaceAll(RegExp(r'/+$'), '');
      return host.endsWith('/api') ? host : '$host/api';
    }
    if (kReleaseMode) {
      return apiProduksi;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  /// URL dasar penyimpanan aset gambar di backend Laravel:
  /// - Web: /api/gambar (butuh header CORS untuk Chrome)
  /// - Mobile/Desktop: /storage/produk (file statis via symlink public/storage,
  ///   dilayani langsung web server tanpa boot framework Laravel — jauh lebih cepat)
  static String get storageUrl {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    if (kIsWeb) {
      return base.endsWith('/api') ? '$base/gambar' : '$base/api/gambar';
    }
    final host = base.replaceAll(RegExp(r'/api$'), '');
    return '$host/storage/produk';
  }

  /// Ubah path relatif dari backend (mis. `/storage/profil/a.jpg`) menjadi URL
  /// lengkap berdasarkan host API aktif. URL lengkap dikembalikan apa adanya.
  static String urlAbsolut(String path) {
    final p = path.trim();
    if (p.isEmpty ||
        p.startsWith('http://') ||
        p.startsWith('https://') ||
        p.startsWith('data:') ||
        p.startsWith('assets/')) {
      return p;
    }
    final host = baseUrl
        .replaceAll(RegExp(r'/+$'), '')
        .replaceAll(RegExp(r'/api$'), '');
    return p.startsWith('/') ? '$host$p' : '$host/$p';
  }

  static const Duration batasWaktu = Duration(seconds: 20);

  /// ID pelanggan statis untuk mode tamu / identitas fallback (PRD UTS).
  /// Bearer token tetap diprioritaskan backend bila pengguna sudah login.
  static const int pelangganId = 1;

  /// Mode tugas UTS: build dengan `--dart-define=MODE_UTS=true` agar tombol
  /// SIMULASI BAYAR tetap tampil di APK release untuk penguji.
  /// Backend juga harus memakai MODE_UTS=true (tidak pernah aktif di produksi).
  static const bool modeUts = bool.fromEnvironment('MODE_UTS');

  /// Harus sama dengan MIDTRANS_IS_PRODUCTION di backend. Default sandbox;
  /// build dengan `--dart-define=MIDTRANS_PRODUCTION=true` saat memakai key produksi.
  static const bool midtransProduksi = bool.fromEnvironment(
    'MIDTRANS_PRODUCTION',
  );

  static String get midtransRedirectBase => midtransProduksi
      ? 'https://app.midtrans.com/snap/v4/redirection'
      : 'https://app.sandbox.midtrans.com/snap/v4/redirection';
}
