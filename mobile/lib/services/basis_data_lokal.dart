import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Penyimpanan lokal SQLite untuk cache data server & antrean sinkronisasi offline.
///
/// - Tabel `cache_respons` menyimpan isi `data` dari respons API yang sukses
///   (JSON) per kunci untuk mode baca offline.
/// - Tabel `antrean_sinkronisasi` menyimpan mutasi (POST/PUT/DELETE) yang gagal
///   karena offline agar otomatis disinkronkan saat koneksi kembali.
///
/// Semua operasi aman dipanggil di platform tanpa SQLite (web, test):
/// kegagalan ditelan dan cache dianggap kosong.
class BasisDataLokal {
  static const String _namaBerkas = 'me_cache.db';
  static const int _versi = 2;
  static const String _tabel = 'cache_respons';
  static const String _tabelAntrean = 'antrean_sinkronisasi';

  static Database? _db;
  static Future<Database?>? _membuka;

  /// Memberi tahu UI bahwa data yang tampil berasal dari cache (offline).
  static final ValueNotifier<bool> dataDariCacheNotifier = ValueNotifier<bool>(
    false,
  );

  /// Jumlah mutasi yang masih menunggu disinkronkan ke server.
  static final ValueNotifier<int> jumlahAntreanNotifier = ValueNotifier<int>(0);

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
        onCreate: (db, versi) async {
          await db.execute('''
            CREATE TABLE $_tabel (
              kunci TEXT PRIMARY KEY,
              json TEXT NOT NULL,
              diperbarui INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE $_tabelAntrean (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              metode TEXT NOT NULL,
              url TEXT NOT NULL,
              body TEXT,
              headers TEXT,
              dibuat INTEGER NOT NULL
            )
          ''');
        },
        onUpgrade: (db, lama, baru) async {
          if (lama < 2) {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS $_tabelAntrean (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                metode TEXT NOT NULL,
                url TEXT NOT NULL,
                body TEXT,
                headers TEXT,
                dibuat INTEGER NOT NULL
              )
            ''');
          }
        },
      );
      await _perbaruiJumlahAntrean(_db!);
      return _db;
    } catch (e) {
      debugPrint('SQLite tidak tersedia, cache lokal dinonaktifkan: $e');
      _membuka = null;
      return null;
    }
  }

  static Future<void> _perbaruiJumlahAntrean(Database db) async {
    try {
      final hasil = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $_tabelAntrean',
      );
      final total = (hasil.first['total'] as int?) ?? 0;
      jumlahAntreanNotifier.value = total;
    } catch (_) {}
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

  /// Tambahkan mutasi HTTP ke antrean sinkronisasi offline.
  static Future<int?> tambahAntrean({
    required String metode,
    required String url,
    Object? body,
    Map<String, String>? headers,
  }) async {
    try {
      final db = await _buka();
      if (db == null) return null;
      final id = await db.insert(_tabelAntrean, {
        'metode': metode.toUpperCase(),
        'url': url,
        'body': body == null ? null : jsonEncode(body),
        'headers': headers == null ? null : jsonEncode(headers),
        'dibuat': DateTime.now().millisecondsSinceEpoch,
      });
      await _perbaruiJumlahAntrean(db);
      return id;
    } catch (e) {
      debugPrint('Gagal menambah antrean sinkronisasi: $e');
      return null;
    }
  }

  /// Ganti body item antrean (mis. jumlah item tas yang diubah saat masih offline).
  /// Mengembalikan true bila baris ditemukan dan diperbarui.
  static Future<bool> ubahBodyAntrean(int id, Object? body) async {
    try {
      final db = await _buka();
      if (db == null) return false;
      final n = await db.update(
        _tabelAntrean,
        {'body': body == null ? null : jsonEncode(body)},
        where: 'id = ?',
        whereArgs: [id],
      );
      return n > 0;
    } catch (e) {
      debugPrint('Gagal mengubah antrean #$id: $e');
      return false;
    }
  }

  /// Ambil seluruh item antrean sinkronisasi secara FIFO.
  static Future<List<Map<String, dynamic>>> ambilAntrean() async {
    try {
      final db = await _buka();
      if (db == null) return const [];
      return await db.query(_tabelAntrean, orderBy: 'id ASC');
    } catch (e) {
      debugPrint('Gagal membaca antrean sinkronisasi: $e');
      return const [];
    }
  }

  /// Hapus satu item antrean setelah berhasil dikirim ke server.
  static Future<void> hapusAntrean(int id) async {
    try {
      final db = await _buka();
      if (db == null) return;
      await db.delete(_tabelAntrean, where: 'id = ?', whereArgs: [id]);
      await _perbaruiJumlahAntrean(db);
    } catch (e) {
      debugPrint('Gagal menghapus antrean #$id: $e');
    }
  }

  /// Kosongkan seluruh antrean sinkronisasi (mis. saat logout).
  static Future<void> kosongkanAntrean() async {
    try {
      final db = await _buka();
      if (db == null) return;
      await db.delete(_tabelAntrean);
      await _perbaruiJumlahAntrean(db);
    } catch (e) {
      debugPrint('Gagal mengosongkan antrean sinkronisasi: $e');
    }
  }
}
