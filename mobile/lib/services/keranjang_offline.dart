import 'package:flutter/foundation.dart';

import '../constants.dart';
import '../models/produk.dart';
import 'basis_data_lokal.dart';
import 'state_pengguna.dart';

/// Tas belanja offline-first.
///
/// Saat tidak ada koneksi, item yang ditambahkan/diubah/dihapus disimpan di
/// antrean sinkronisasi ([BasisDataLokal]) dan ditampilkan langsung di tas
/// dengan penanda `tertunda`. Setelah koneksi kembali, antrean dikirim ke
/// server dan tas dimuat ulang dari server.
///
/// ID item tertunda bernilai negatif (`-idAntrean`) supaya tidak bentrok
/// dengan ID item server.
class KeranjangOffline {
  KeranjangOffline._();

  static String get _kunciTertunda =>
      'pribadi:${StatePengguna.pelangganIdNotifier.value ?? 'tamu'}:keranjang_tertunda';

  static String get _kunciKeranjang =>
      'pribadi:${StatePengguna.pelangganIdNotifier.value ?? 'tamu'}:keranjang';

  /// ID item tertunda (negatif) dari ID baris antrean.
  static int idItem(int idAntrean) => -idAntrean;

  static bool apakahTertunda(int idItem) => idItem < 0;

  static int idAntreanDari(int idItem) => -idItem;

  // ------------------------------------------------------------------ simpan

  static Future<Map<String, Map<String, dynamic>>> _bacaTertunda() async {
    final mentah = await BasisDataLokal.baca(_kunciTertunda);
    if (mentah is! Map) return <String, Map<String, dynamic>>{};
    return mentah.map(
      (k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)),
    );
  }

  static Future<void> _simpanTertunda(Map<String, Map<String, dynamic>> data) =>
      BasisDataLokal.simpan(_kunciTertunda, data);

  /// Ringkasan produk/varian dari cache katalog (untuk ditampilkan offline).
  static Future<Map<String, dynamic>?> _ringkasanProduk(
    int produkId,
    int varianId,
  ) async {
    Produk? produk;

    final detail = await BasisDataLokal.baca('publik:produk_detail:$produkId');
    if (detail is Map) {
      produk = Produk.fromJson(Map<String, dynamic>.from(detail));
    } else {
      final daftar = await BasisDataLokal.baca('publik:produk:|');
      if (daftar is List) {
        for (final p in daftar) {
          if (p is Map && p['id'] == produkId) {
            produk = Produk.fromJson(Map<String, dynamic>.from(p));
            break;
          }
        }
      }
    }
    if (produk == null) return null;

    Varian? varian;
    for (final v in produk.varian ?? const <Varian>[]) {
      if (v.id == varianId) {
        varian = v;
        break;
      }
    }

    var gambar = produk.fotoUrl;
    final awalan = '${Konstan.storageUrl}/';
    if (gambar.startsWith(awalan)) gambar = gambar.substring(awalan.length);

    return {
      'produk_id': produk.id,
      'varian_id': varianId,
      'nama_produk': produk.nama,
      'ukuran': varian?.ukuran ?? '',
      'warna': varian?.warna ?? '',
      'harga_satuan': produk.harga,
      'gambar': gambar,
    };
  }

  // ------------------------------------------------------------------ tambah

  /// Catat item baru yang masuk antrean. Bila produk+varian yang sama sudah
  /// tertunda, jumlahnya digabung dan body antrean diperbarui.
  /// Mengembalikan ID baris antrean yang dipakai.
  static Future<int?> catatTambah({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    final tertunda = await _bacaTertunda();

    for (final entri in tertunda.entries) {
      final item = entri.value;
      if (item['produk_id'] == produkId && item['varian_id'] == varianId) {
        final idAntrean = int.tryParse(entri.key);
        if (idAntrean == null) continue;
        final baru = ((item['jumlah'] as int?) ?? 0) + jumlah;
        final ok = await BasisDataLokal.ubahBodyAntrean(idAntrean, {
          'produk_id': produkId,
          'varian_id': varianId,
          'jumlah': baru,
        });
        if (ok) {
          item['jumlah'] = baru;
          await _simpanTertunda(tertunda);
          return idAntrean;
        }
      }
    }

    final idAntrean = await BasisDataLokal.tambahAntrean(
      metode: 'POST',
      url: '${Konstan.baseUrl}/keranjang',
      body: {'produk_id': produkId, 'varian_id': varianId, 'jumlah': jumlah},
    );
    if (idAntrean == null) return null;

    final ringkasan =
        await _ringkasanProduk(produkId, varianId) ??
        {
          'produk_id': produkId,
          'varian_id': varianId,
          'nama_produk': 'Produk #$produkId',
          'ukuran': '',
          'warna': '',
          'harga_satuan': 0,
          'gambar': null,
        };
    ringkasan['jumlah'] = jumlah;
    tertunda['$idAntrean'] = ringkasan;
    await _simpanTertunda(tertunda);
    return idAntrean;
  }

  // ------------------------------------------------------------- ubah / hapus

  /// Ubah jumlah item yang belum terkirim. true bila item ditemukan.
  static Future<bool> ubahJumlahTertunda(int idItem, int jumlah) async {
    final idAntrean = idAntreanDari(idItem);
    final tertunda = await _bacaTertunda();
    final item = tertunda['$idAntrean'];
    if (item == null) return false;

    final ok = await BasisDataLokal.ubahBodyAntrean(idAntrean, {
      'produk_id': item['produk_id'],
      'varian_id': item['varian_id'],
      'jumlah': jumlah,
    });
    if (!ok) return false;
    item['jumlah'] = jumlah;
    await _simpanTertunda(tertunda);
    return true;
  }

  /// Hapus item yang belum terkirim (batalkan dari antrean).
  static Future<bool> hapusTertunda(int idItem) async {
    final idAntrean = idAntreanDari(idItem);
    final tertunda = await _bacaTertunda();
    final ada = tertunda.remove('$idAntrean') != null;
    await BasisDataLokal.hapusAntrean(idAntrean);
    await _simpanTertunda(tertunda);
    return ada;
  }

  /// Dipanggil setelah satu item antrean berhasil dikirim ke server.
  static Future<void> selesaiSinkron(int idAntrean) async {
    final tertunda = await _bacaTertunda();
    if (tertunda.remove('$idAntrean') != null) {
      await _simpanTertunda(tertunda);
    }
  }

  /// Terapkan PUT/DELETE item server yang tertunda ke salinan cache tas,
  /// supaya tampilan offline langsung mencerminkan perubahan.
  static Future<void> terapkanPerubahanServerKeCache({
    required String metode,
    required int idItem,
    Map<String, dynamic>? body,
  }) async {
    try {
      final cache = await BasisDataLokal.baca(_kunciKeranjang);
      if (cache is! Map) return;
      final data = Map<String, dynamic>.from(cache);
      final items = ((data['items'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (metode.toUpperCase() == 'DELETE') {
        items.removeWhere((e) => e['id'] == idItem);
      } else {
        for (final e in items) {
          if (e['id'] != idItem) continue;
          final jumlah = body?['jumlah'];
          if (jumlah is int) {
            e['jumlah'] = jumlah;
            e['subtotal_item'] = ((e['harga_satuan'] as int?) ?? 0) * jumlah;
          }
          e['tertunda'] = true;
        }
      }
      data['items'] = items;
      data['subtotal'] = items.fold<int>(
        0,
        (sum, e) => sum + ((e['subtotal_item'] as int?) ?? 0),
      );
      await BasisDataLokal.simpan(_kunciKeranjang, data);
    } catch (e) {
      debugPrint('Gagal menerapkan perubahan tertunda ke cache tas: $e');
    }
  }

  // ----------------------------------------------------------------- gabung

  /// Gabungkan item tertunda ke data tas dari server/cache untuk ditampilkan.
  static Future<Map<String, dynamic>> gabungkan(
    Map<String, dynamic> data,
  ) async {
    final tertunda = await _bacaTertunda();
    if (tertunda.isEmpty) return data;

    // Buang entri yatim: baris antreannya sudah tidak ada.
    final antrean = await BasisDataLokal.ambilAntrean();
    final idAda = antrean.map((e) => e['id']).whereType<int>().toSet();
    final yatim = tertunda.keys
        .where((k) => !idAda.contains(int.tryParse(k)))
        .toList();
    if (yatim.isNotEmpty) {
      for (final k in yatim) {
        tertunda.remove(k);
      }
      await _simpanTertunda(tertunda);
    }
    if (tertunda.isEmpty) return data;

    final items = ((data['items'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    var tambahan = 0;
    for (final entri in tertunda.entries) {
      final idAntrean = int.tryParse(entri.key);
      if (idAntrean == null) continue;
      final item = entri.value;
      final jumlah = (item['jumlah'] as int?) ?? 1;
      final harga = (item['harga_satuan'] as int?) ?? 0;
      items.add({
        'id': idItem(idAntrean),
        'produk_id': item['produk_id'],
        'varian_id': item['varian_id'],
        'nama_produk': item['nama_produk'],
        'ukuran': item['ukuran'],
        'warna': item['warna'],
        'harga_satuan': harga,
        'jumlah': jumlah,
        'subtotal_item': harga * jumlah,
        'gambar': item['gambar'],
        'tertunda': true,
      });
      tambahan += harga * jumlah;
    }

    return {
      ...data,
      'items': items,
      'subtotal': ((data['subtotal'] as int?) ?? 0) + tambahan,
    };
  }
}
