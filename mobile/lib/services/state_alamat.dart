import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/alamat.dart';
import 'layanan_api.dart';
import 'state_pengguna.dart';

/// Hasil operasi tulis buku alamat: [alamat] terisi bila sukses, [galat] bila gagal.
typedef HasilAlamat = ({Alamat? alamat, String? galat});

/// Buku alamat pelanggan — sumber tunggal untuk halaman Akun dan Checkout.
///
/// Data utama ada di server (`/api/alamat`) agar sama di semua perangkat dan
/// bisa dipakai backend saat checkout (`alamat_id`). Salinan terakhir disimpan
/// di SharedPreferences supaya daftar tetap tampil saat offline.
class StateAlamat {
  StateAlamat._();

  static final ValueNotifier<List<Alamat>> daftarNotifier =
      ValueNotifier<List<Alamat>>(const []);
  static final ValueNotifier<bool> memuatNotifier = ValueNotifier<bool>(false);

  static List<Alamat> get daftar => daftarNotifier.value;

  static Alamat? get alamatUtama {
    final list = daftarNotifier.value;
    if (list.isEmpty) return null;
    return list.firstWhere((a) => a.utama, orElse: () => list.first);
  }

  static int? get _pelangganId => StatePengguna.pelangganIdNotifier.value;
  static String get _kunciCache => 'buku_alamat_cache_${_pelangganId ?? 0}';

  /// Kunci penyimpanan lama (sebelum buku alamat tersimpan di server).
  static String get _kunciLama => 'buku_alamat_${_pelangganId ?? 0}';

  static Future<void>? _muatBerjalan;

  /// Muat daftar dari server (sekaligus migrasi alamat lama dari HP).
  /// Panggilan bersamaan digabung menjadi satu permintaan.
  static Future<void> muat() {
    return _muatBerjalan ??= _muat().whenComplete(() => _muatBerjalan = null);
  }

  static Future<void> _muat() async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      daftarNotifier.value = const [];
      return;
    }
    memuatNotifier.value = true;
    try {
      await _migrasiAlamatLokalLama();
      final respon = await LayananApi.ambilAlamat();
      if (respon.berhasil && respon.data is List) {
        _terapkanDaftarServer(respon.data as List);
      } else if (daftarNotifier.value.isEmpty) {
        await _muatCache();
      }
    } finally {
      memuatNotifier.value = false;
    }
  }

  static void _terapkanDaftarServer(List data) {
    final list = data
        .whereType<Map>()
        .map((e) => Alamat.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    daftarNotifier.value = List.unmodifiable(list);
    _simpanCache();
  }

  static Future<void> _muatCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kunciCache);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => Alamat.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      daftarNotifier.value = List.unmodifiable(list);
    } catch (_) {}
  }

  static Future<void> _simpanCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kunciCache,
        jsonEncode(daftarNotifier.value.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Unggah alamat yang dulu hanya disimpan di HP, lalu hapus data lama itu.
  static Future<void> _migrasiAlamatLokalLama() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kunciLama);
      if (raw == null || raw.isEmpty) return;
      final lama = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => Alamat.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      var semuaTerunggah = true;
      for (final alamat in lama) {
        final respon = await LayananApi.tambahAlamat(alamat.toServerJson());
        if (!respon.berhasil) semuaTerunggah = false;
      }
      if (semuaTerunggah) await prefs.remove(_kunciLama);
    } catch (_) {}
  }

  static String _pesanGalat(String? pesan, Map<String, dynamic>? errors) {
    final pertama = errors?.values
        .expand((v) => v is List ? v : [v])
        .map((v) => v.toString())
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');
    if (pertama != null && pertama.isNotEmpty) return pertama;
    return (pesan == null || pesan.isEmpty)
        ? 'Gagal menyimpan alamat. Periksa koneksi Anda.'
        : pesan;
  }

  /// Simpan alamat baru, atau perbarui bila sudah punya [Alamat.serverId].
  static Future<HasilAlamat> simpan(Alamat alamat) async {
    final respon = alamat.tersimpanDiServer
        ? await LayananApi.ubahAlamat(alamat.serverId!, alamat.toServerJson())
        : await LayananApi.tambahAlamat(alamat.toServerJson());

    if (!respon.berhasil || respon.data is! Map) {
      return (alamat: null, galat: _pesanGalat(respon.message, respon.errors));
    }
    final tersimpan = Alamat.fromJson(
      Map<String, dynamic>.from(respon.data as Map),
    );
    await muat();
    return (alamat: tersimpan, galat: null);
  }

  static Future<String?> jadikanUtama(Alamat alamat) async {
    if (!alamat.tersimpanDiServer) return 'Alamat belum tersimpan di server.';
    final respon = await LayananApi.jadikanAlamatUtama(alamat.serverId!);
    if (respon.berhasil && respon.data is List) {
      _terapkanDaftarServer(respon.data as List);
      return null;
    }
    return _pesanGalat(respon.message, respon.errors);
  }

  static Future<String?> hapus(Alamat alamat) async {
    if (!alamat.tersimpanDiServer) return 'Alamat belum tersimpan di server.';
    final respon = await LayananApi.hapusAlamat(alamat.serverId!);
    if (respon.berhasil && respon.data is List) {
      _terapkanDaftarServer(respon.data as List);
      return null;
    }
    return _pesanGalat(respon.message, respon.errors);
  }

  /// Dipanggil saat logout agar alamat akun lain tidak terlihat.
  static void reset() {
    daftarNotifier.value = const [];
  }
}
