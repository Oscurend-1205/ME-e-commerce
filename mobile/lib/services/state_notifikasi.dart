import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'state_pengguna.dart';

/// Jenis notifikasi yang dikelola pusat notifikasi (selain chat).
enum TipeNotifikasi { pesanan, sistem }

/// Satu entri notifikasi non-chat (pesanan, sistem).
class ItemNotifikasi {
  final String id;
  final String judul;
  final String pesan;
  final TipeNotifikasi tipe;
  final DateTime waktu;
  final bool sudahDibaca;
  final String? nomorPesanan;

  const ItemNotifikasi({
    required this.id,
    required this.judul,
    required this.pesan,
    required this.tipe,
    required this.waktu,
    this.sudahDibaca = false,
    this.nomorPesanan,
  });

  ItemNotifikasi copyWith({bool? sudahDibaca}) => ItemNotifikasi(
        id: id,
        judul: judul,
        pesan: pesan,
        tipe: tipe,
        waktu: waktu,
        sudahDibaca: sudahDibaca ?? this.sudahDibaca,
        nomorPesanan: nomorPesanan,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'pesan': pesan,
        'tipe': tipe.name,
        'waktu': waktu.toIso8601String(),
        'sudahDibaca': sudahDibaca,
        'nomorPesanan': nomorPesanan,
      };

  factory ItemNotifikasi.fromJson(Map<String, dynamic> json) => ItemNotifikasi(
        id: json['id'] as String,
        judul: json['judul'] as String,
        pesan: json['pesan'] as String,
        tipe: TipeNotifikasi.values.firstWhere(
          (e) => e.name == (json['tipe'] as String? ?? 'sistem'),
          orElse: () => TipeNotifikasi.sistem,
        ),
        waktu: DateTime.tryParse(json['waktu'] as String? ?? '') ??
            DateTime.now(),
        sudahDibaca: json['sudahDibaca'] as bool? ?? false,
        nomorPesanan: json['nomorPesanan'] as String?,
      );
}

/// State pusat notifikasi non-chat. Pola singleton statis seperti [StateChat].
///
/// Riwayat disimpan di SharedPreferences per pelanggan agar tetap ada setelah
/// aplikasi ditutup.
class StateNotifikasi {
  StateNotifikasi._();

  static final ValueNotifier<List<ItemNotifikasi>> daftarNotifier =
      ValueNotifier<List<ItemNotifikasi>>(<ItemNotifikasi>[]);

  static int get jumlahBelumDibaca =>
      daftarNotifier.value.where((e) => !e.sudahDibaca).length;

  static final ValueNotifier<int> jumlahBelumDibacaNotifier =
      ValueNotifier<int>(0);

  static const int _batasMaksimal = 50;

  static String get _kunci =>
      'notifikasi_riwayat_${StatePengguna.pelangganIdNotifier.value ?? 0}';

  static Future<void> inisialisasi() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kunci);
    if (raw == null || raw.isEmpty) {
      daftarNotifier.value = <ItemNotifikasi>[];
      jumlahBelumDibacaNotifier.value = 0;
      return;
    }
    try {
      final list = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) =>
              ItemNotifikasi.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      daftarNotifier.value = list;
      jumlahBelumDibacaNotifier.value =
          list.where((e) => !e.sudahDibaca).length;
    } catch (_) {
      daftarNotifier.value = <ItemNotifikasi>[];
      jumlahBelumDibacaNotifier.value = 0;
    }
  }

  /// Tambah notifikasi baru (di-prepend). Dedup berdasarkan [ItemNotifikasi.id].
  static Future<void> tambah(ItemNotifikasi item) async {
    final existing = List<ItemNotifikasi>.from(daftarNotifier.value);
    existing.removeWhere((e) => e.id == item.id);
    existing.insert(0, item);
    if (existing.length > _batasMaksimal) {
      existing.removeRange(_batasMaksimal, existing.length);
    }
    daftarNotifier.value = existing;
    jumlahBelumDibacaNotifier.value =
        existing.where((e) => !e.sudahDibaca).length;
    await _simpan();
  }

  static Future<void> tandaiDibaca(String id) async {
    final list = daftarNotifier.value
        .map((e) => e.id == id ? e.copyWith(sudahDibaca: true) : e)
        .toList();
    daftarNotifier.value = list;
    jumlahBelumDibacaNotifier.value =
        list.where((e) => !e.sudahDibaca).length;
    await _simpan();
  }

  static Future<void> tandaiSemuaDibaca() async {
    final list =
        daftarNotifier.value.map((e) => e.copyWith(sudahDibaca: true)).toList();
    daftarNotifier.value = list;
    jumlahBelumDibacaNotifier.value = 0;
    await _simpan();
  }

  static Future<void> hapus(String id) async {
    final list =
        daftarNotifier.value.where((e) => e.id != id).toList();
    daftarNotifier.value = list;
    jumlahBelumDibacaNotifier.value =
        list.where((e) => !e.sudahDibaca).length;
    await _simpan();
  }

  /// Dipanggil saat logout: kosongkan daftar di memori.
  static Future<void> bersihkanSesuaiPengguna() async {
    daftarNotifier.value = <ItemNotifikasi>[];
    jumlahBelumDibacaNotifier.value = 0;
  }

  static Future<void> _simpan() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(
      daftarNotifier.value.map((e) => e.toJson()).toList(),
    );
    await prefs.setString(_kunci, json);
  }
}
