import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../domain/aturan_profil.dart';
import '../domain/penyedia_foto.dart';
import '../domain/usecases/keluar_akun.dart';
import '../domain/usecases/ubah_foto_profil.dart';

enum JenisPesanAkun { netral, sukses, galat }

/// Pesan singkat untuk ditampilkan halaman (snackbar).
class PesanAkun {
  final String teks;
  final JenisPesanAkun jenis;

  /// Sertakan tombol "Pengaturan" (izin ditolak permanen).
  final bool denganAksiPengaturan;

  const PesanAkun(
    this.teks, {
    this.jenis = JenisPesanAkun.netral,
    this.denganAksiPengaturan = false,
  });
}

/// Status layar Akun: keluar, ganti foto profil, ubah profil lokal.
/// State global (sesi, foto, nama, email) disuntik sebagai closure.
class AkunController extends ChangeNotifier {
  final KeluarAkun _keluar;
  final UbahFotoProfil _ubahFoto;
  final Future<void> Function() _bukaPengaturan;
  final void Function() _akhiriSesiLokal;
  final Future<void> Function() _sinkronkanKeranjang;
  final void Function(String url) _setFoto;
  final void Function(String nama) _setNama;
  final void Function(String email) _setEmail;

  AkunController({
    required KeluarAkun keluar,
    required UbahFotoProfil ubahFoto,
    required Future<void> Function() bukaPengaturan,
    required void Function() akhiriSesiLokal,
    required Future<void> Function() sinkronkanKeranjang,
    required void Function(String url) setFoto,
    required void Function(String nama) setNama,
    required void Function(String email) setEmail,
  }) : _keluar = keluar,
       _ubahFoto = ubahFoto,
       _bukaPengaturan = bukaPengaturan,
       _akhiriSesiLokal = akhiriSesiLokal,
       _sinkronkanKeranjang = sinkronkanKeranjang,
       _setFoto = setFoto,
       _setNama = setNama,
       _setEmail = setEmail;

  bool sedangMengunggahFoto = false;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  /// Keluar dari akun. Sesi lokal selalu diakhiri. Mengembalikan pesan untuk
  /// pengguna, atau null bila layar sudah ditutup.
  Future<String?> keluar() async {
    final hasil = await _keluar();
    _akhiriSesiLokal();
    if (_dibuang) return null;
    return hasil is Sukses ? 'Anda telah keluar.' : 'Sesi lokal diakhiri.';
  }

  /// Dipanggil setelah akun terhapus di server (dialog ditutup sukses).
  void setelahAkunDihapus() => _akhiriSesiLokal();

  /// Dipanggil setelah pengguna berhasil masuk lewat layar login.
  Future<void> setelahMasuk() => _sinkronkanKeranjang();

  Future<void> bukaPengaturan() => _bukaPengaturan();

  /// Menyimpan perubahan profil (lokal). Kolom kosong diabaikan.
  PerubahanProfil simpanProfil(String namaMentah, String emailMentah) {
    final perubahan = AturanProfil.normalisasi(namaMentah, emailMentah);
    if (perubahan.nama != null) _setNama(perubahan.nama!);
    if (perubahan.email != null) _setEmail(perubahan.email!);
    return perubahan;
  }

  /// Ganti foto profil dari [sumber]. Setiap tahap melaporkan pesan lewat
  /// [saatPesan]; tidak ada pesan setelah controller dibuang.
  Future<void> ubahFoto(
    SumberFoto sumber, {
    required void Function(PesanAkun pesan) saatPesan,
  }) async {
    void lapor(PesanAkun p) {
      if (!_dibuang) saatPesan(p);
    }

    final hasil = await _ubahFoto(
      sumber,
      masihAktif: () => !_dibuang,
      saatMengunggah: () {
        sedangMengunggahFoto = true;
        _kabari();
        lapor(const PesanAkun('Mengunggah foto profil...'));
      },
    );
    if (_dibuang) return;
    sedangMengunggahFoto = false;
    _kabari();

    switch (hasil) {
      case IzinFotoDitolak(:final sumber, :final permanen):
        final nama = sumber == SumberFoto.kamera ? 'kamera' : 'galeri';
        final tujuan = sumber == SumberFoto.kamera
            ? 'mengambil foto'
            : 'memilih foto';
        lapor(
          PesanAkun(
            permanen
                ? 'Izin $nama ditolak permanen. Aktifkan di Pengaturan aplikasi.'
                : 'Izin $nama diperlukan untuk $tujuan.',
            denganAksiPengaturan: permanen,
          ),
        );
      case PemilihanFotoBatal():
        break;
      case FotoProfilTerunggah(:final url):
        if (url != null && url.isNotEmpty) _setFoto(url);
        lapor(
          const PesanAkun(
            'Foto profil berhasil diperbarui.',
            jenis: JenisPesanAkun.sukses,
          ),
        );
      case UnggahFotoGagal(:final pesan):
        lapor(
          PesanAkun(
            pesan.isNotEmpty ? pesan : 'Gagal mengunggah foto profil.',
            jenis: JenisPesanAkun.galat,
          ),
        );
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
