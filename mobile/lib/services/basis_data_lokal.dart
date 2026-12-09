import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Penyimpanan lokal SQLite untuk cache data server.
///
/// Tabel `cache_respons` menyimpan isi `data` dari respons API yang sukses
/// (JSON) per kunci. Saat server tidak terjangkau, lapisan API membaca
/// kembali dari sini sehingga katalog dan keranjang terakhir tetap tampil.
///
/// Semua operasi aman dipanggil di platform tanpa SQLite (web, test):
/// kegagalan ditelan dan cache dianggap kosong.
class BasisDataLokal {
  static const String _namaBerkas = 'me_cache.db';
  static const int _versi = 1;
  static const String _tabel = 'cache_respons';

  static Database? _db;
  static Future<Database?>? _membuka;

  /// Memberi tahu UI bahwa data yang tampil berasal dari cache (offline).
  static final ValueNotifier<bool> dataDariCacheNotifier =
      ValueNotifier<bool>(false);

  static Future<Database?> _buka() {
    if (_db != null) return Future.value(_db);
    return _membuka ??= _bukaBasisData();
  }

  static Future<Database?> _bukaBasisData() async {
    if (kIsWeb) return null;
    try {
      final folder = await getDatabasesPath();
      _db = await openDatabase(
        p.join(folder, _namaBerkas),
        version: _versi,
        onCreate: (db, versi) => db.execute('''
          CREATE TABLE $_tabel (
            kunci TEXT PRIMARY KEY,
            json TEXT NOT NULL,
            diperbarui INTEGER NOT NULL
          )
        '''),
      );
      return _db;
    } catch (e) {
      debugPrint('SQLite tidak tersedia, cache lokal dinonaktifkan: $e');
      _membuka = null;
      return null;
    }
  }

  /// Simpan [data] (hasil jsonDecode) untuk [kunci]. Menimpa data lama.
  static Future<void> simpan(String kunci, Object? data) async {
    try {
      final db = await _buka();
      if (db == null) return;
      await db.insert(_tabel, {
        'kunci': kunci,
        'json': jsonEncode(data),
        'diperbarui': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint('Gagal menyimpan cache "$kunci": $e');
    }
  }

  /// Baca data tersimpan untuk [kunci]; null bila belum ada.
  static Future<Object?> baca(String kunci) async {
    try {
      final db = await _buka();
      if (db == null) return null;
      final baris = await db.query(
        _tabel,
        columns: ['json'],
        where: 'kunci = ?',
        whereArgs: [kunci],
        limit: 1,
      );
      if (baris.isEmpty) return null;
      return jsonDecode(baris.first['json'] as String);
    } catch (e) {
      debugPrint('Gagal membaca cache "$kunci": $e');
      return null;
    }
  }

  /// Hapus semua entri yang kuncinya diawali [awalan] (mis. data pribadi
  /// saat logout).
  static Future<void> hapusDenganAwalan(String awalan) async {
    try {
      final db = await _buka();
      if (db == null) return;
      await db.delete(
        _tabel,
        where: 'substr(kunci, 1, ?) = ?',
        whereArgs: [awalan.length, awalan],
      );
    } catch (e) {
      debugPrint('Gagal menghapus cache "$awalan": $e');
    }
  }
}
