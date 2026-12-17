import '../../../core/hasil.dart';
import 'sesi_pengguna.dart';

/// Kontrak sumber data autentikasi. Domain hanya bergantung pada ini.
abstract class AuthRepository {
  Future<Hasil<HasilAutentikasi>> masuk({
    required String email,
    required String password,
  });

  Future<Hasil<HasilAutentikasi>> daftar({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
  });

  Future<Hasil<HasilAutentikasi>> masukGoogle(String idToken);

  /// Sukses berisi pesan dari server.
  Future<Hasil<String>> kirimKodeReset(String email);

  Future<Hasil<String>> resetPassword({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  });

  Future<Hasil<void>> perbaruiProfil({
    required String nama,
    required String noTelp,
  });
}

/// Pengambil ID token Google (dipisah agar tes tidak memerlukan plugin).
abstract class PenyediaTokenGoogle {
  /// Sukses berisi ID token. Gagal bila token kosong atau pengguna membatalkan.
  Future<Hasil<String>> ambilIdToken();
}
