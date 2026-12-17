import '../../../core/hasil.dart';

/// Kontrak operasi akun ke server. Domain hanya bergantung pada ini.
abstract class AkunRepository {
  /// Keluar di server. Sukses = server mengakhiri sesi; Gagal = hanya sesi
  /// lokal yang diakhiri (pemanggil tetap mengosongkan sesi lokal).
  Future<Hasil<void>> logout();

  /// Hapus akun permanen. Gagal membawa pesan server (password salah, dll.).
  Future<Hasil<void>> hapusAkun(String password);

  /// Unggah foto profil. Sukses membawa URL foto baru (null bila server tidak
  /// mengirimnya). Gagal membawa pesan server (boleh kosong).
  Future<Hasil<String?>> unggahFotoProfil(String pathFile);
}
