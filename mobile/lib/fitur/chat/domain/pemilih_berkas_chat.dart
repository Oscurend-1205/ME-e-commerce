import 'dart:typed_data';

import '../../../core/hasil.dart';

enum SumberFoto { galeri, kamera }

/// Berkas yang dipilih pengguna (foto/dokumen) beserta isinya.
class BerkasChat {
  final String nama;
  final Uint8List bytes;

  const BerkasChat({required this.nama, required this.bytes});
}

/// Kontrak pemilih berkas (kamera, galeri, dokumen). Implementasi memakai plugin.
abstract class PemilihBerkasChat {
  /// Foto untuk lampiran chat; `null` bila dibatalkan.
  Future<BerkasChat?> pilihFoto(SumberFoto sumber);

  /// Dokumen; `null` bila dibatalkan, [Gagal] bila berkas tak terbaca.
  Future<Hasil<BerkasChat>?> pilihDokumen();

  /// Gambar dari galeri untuk foto/latar grup; `null` bila dibatalkan.
  Future<BerkasChat?> pilihGambarGrup({required bool latar});
}
