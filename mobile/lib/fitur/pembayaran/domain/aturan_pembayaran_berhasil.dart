import 'package:intl/intl.dart';

/// Aturan murni halaman "pembayaran berhasil".
class AturanPembayaranBerhasil {
  const AturanPembayaranBerhasil._();

  /// Nama panggilan: "Klien" bila kosong/Tamu, selain itu kata pertama.
  static String namaDepan(String nama) {
    final bersih = nama.trim();
    if (bersih.isEmpty || bersih == 'Tamu') return 'Klien';
    return bersih.split(' ').first;
  }

  static String labelStatus(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'dibayar':
      case 'diproses':
      case 'dikirim':
      case 'selesai':
        return 'LUNAS';
      case 'dibatalkan':
        return 'DIBATALKAN';
      default:
        return 'TERKONFIRMASI';
    }
  }

  /// Dibuat + 3 hari; "± 3 hari kerja" bila tanggal kosong/tidak valid.
  static String estimasiKedatangan(String? dibuat) {
    if (dibuat == null) return '± 3 hari kerja';
    try {
      final tanggal = DateTime.parse(dibuat).add(const Duration(days: 3));
      return DateFormat('d MMMM y, HH:mm', 'id_ID').format(tanggal);
    } catch (_) {
      return '± 3 hari kerja';
    }
  }

  static const _peta = <String, ({double lat, double lng})>{
    'malang': (lat: -7.9666, lng: 112.6326),
    'surabaya': (lat: -7.2575, lng: 112.7521),
    'semarang': (lat: -6.9667, lng: 110.4167),
    'yogyakarta': (lat: -7.7956, lng: 110.3695),
    'jogja': (lat: -7.7956, lng: 110.3695),
    'bandung': (lat: -6.9175, lng: 107.6191),
    'jakarta': (lat: -6.2088, lng: 106.8456),
    'bekasi': (lat: -6.2383, lng: 106.9756),
    'tangerang': (lat: -6.1783, lng: 106.6319),
    'depok': (lat: -6.4025, lng: 106.7942),
    'bogor': (lat: -6.5971, lng: 106.8060),
    'medan': (lat: 3.5952, lng: 98.6722),
    'makassar': (lat: -5.1477, lng: 119.4327),
    'denpasar': (lat: -8.6705, lng: 115.2126),
    'bali': (lat: -8.6705, lng: 115.2126),
    'palembang': (lat: -2.9761, lng: 104.7754),
  };

  /// Koordinat kota dari teks alamat; bawaan Jakarta.
  static ({double lat, double lng}) koordinatTujuan(String? alamat) {
    final lower = (alamat ?? '').toLowerCase();
    for (final e in _peta.entries) {
      if (lower.contains(e.key)) return e.value;
    }
    return (lat: -6.2088, lng: 106.8456);
  }
}
