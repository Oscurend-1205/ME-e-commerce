import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../constants.dart';
import '../models/produk.dart';

/// Cache disk khusus foto katalog agar foto produk tetap tampil saat offline.
///
/// - Masa simpan panjang (90 hari) dan kapasitas besar, berbeda dari cache
///   bawaan yang hanya menyimpan 200 berkas selama 30 hari.
/// - [unduhDiLatarBelakang] mengunduh foto katalog begitu daftar produk
///   berhasil dimuat, sehingga foto produk yang belum pernah dibuka pun
///   sudah tersedia saat koneksi terputus.
class CacheFoto {
  CacheFoto._();

  static const String _kunci = 'fotoKatalogOffline';

  static final CacheManager manager = CacheManager(
    Config(
      _kunci,
      stalePeriod: const Duration(days: 90),
      maxNrOfCacheObjects: 1500,
    ),
  );

  /// URL yang sudah pernah diproses pada sesi ini (hindari cek ulang berulang).
  static final Set<String> _sudahDiproses = <String>{};
  static final List<String> _antrian = <String>[];
  static int _pekerjaAktif = 0;
  static const int _maksPekerja = 3;
  static const int _maksAntrian = 400;

  /// Ambil semua URL foto dari daftar/objek JSON produk lalu unduh diam-diam.
  /// Aman dipanggil berulang; kegagalan (mis. offline) ditelan.
  static void unduhDariDataProduk(Object? data) {
    try {
      final urls = <String>{};
      void tambah(Object? json) {
        if (json is! Map) return;
        final produk = Produk.fromJson(Map<String, dynamic>.from(json));
        urls.addAll(produk.daftarFotoUrl);
      }

      if (data is List) {
        data.forEach(tambah);
      } else {
        tambah(data);
      }
      unduhDiLatarBelakang(urls);
    } catch (e) {
      debugPrint('Gagal menyiapkan unduhan foto katalog: $e');
    }
  }

  static final RegExp _ekstensiGambar = RegExp(
    r'\.(jpe?g|png|webp|gif)(\?.*)?$',
    caseSensitive: false,
  );

  /// Unduh diam-diam semua URL gambar yang ada di JSON apa pun (banner,
  /// lookbook, dll.) agar tetap tampil saat offline walau belum pernah dibuka.
  static void unduhDariJson(Object? data) {
    try {
      final urls = <String>{};
      void telusuri(Object? n) {
        if (n is Map) {
          n.values.forEach(telusuri);
        } else if (n is List) {
          n.forEach(telusuri);
        } else if (n is String && _ekstensiGambar.hasMatch(n.trim())) {
          urls.add(n.trim());
        }
      }

      telusuri(data);
      unduhDiLatarBelakang(urls);
    } catch (e) {
      debugPrint('Gagal menyiapkan unduhan foto: $e');
    }
  }

  /// Antrekan [urls] untuk diunduh ke cache disk (maks 3 unduhan paralel).
  static void unduhDiLatarBelakang(Iterable<String> urls) {
    for (final mentah in urls) {
      final url = Konstan.urlAbsolut(mentah);
      if (!url.startsWith('http')) continue;
      if (!_sudahDiproses.add(url)) continue;
      if (_antrian.length >= _maksAntrian) break;
      _antrian.add(url);
    }
    _jalankan();
  }

  static void _jalankan() {
    while (_pekerjaAktif < _maksPekerja && _antrian.isNotEmpty) {
      final url = _antrian.removeAt(0);
      _pekerjaAktif++;
      unawaited(
        _unduh(url).whenComplete(() {
          _pekerjaAktif--;
          _jalankan();
        }),
      );
    }
  }

  static Future<void> _unduh(String url) async {
    try {
      final ada = await manager.getFileFromCache(url);
      if (ada != null) return;
      await manager.downloadFile(url);
    } catch (_) {
      // Offline atau URL tidak valid: izinkan dicoba lagi pada pemanggilan berikutnya.
      _sudahDiproses.remove(url);
    }
  }
}
