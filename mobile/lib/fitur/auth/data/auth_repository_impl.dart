import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../services/layanan_api.dart';
import '../domain/auth_repository.dart';
import '../domain/sesi_pengguna.dart';
import '../domain/usecases/masuk_dengan_google.dart';

/// Implementasi memakai [LayananApi] (Dio).
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl();

  /// Sesi dari respons datar `{id, token, nama, email, no_telp, foto}`.
  static SesiPengguna _sesiDatar(Map<String, dynamic> d) => SesiPengguna(
    pelangganId: d['id'] as int,
    token: d['token'] as String,
    nama: d['nama'] as String,
    email: d['email'] as String,
    noTelp: d['no_telp'] as String?,
    foto: d['foto'] as String?,
  );

  Hasil<HasilAutentikasi> _datar(ApiResponse r) {
    if (r.berhasil && r.data is Map<String, dynamic>) {
      try {
        return Sukses(
          HasilAutentikasi(
            sesi: _sesiDatar(r.data as Map<String, dynamic>),
            pesan: r.message,
          ),
        );
      } catch (_) {
        return const Gagal('Respons server tidak dikenali.');
      }
    }
    return Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<HasilAutentikasi>> masuk({
    required String email,
    required String password,
  }) async => _datar(await LayananApi.login(email: email, password: password));

  @override
  Future<Hasil<HasilAutentikasi>> daftar({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
  }) async => _datar(
    await LayananApi.register(
      nama: nama,
      email: email,
      password: password,
      noTelp: noTelp,
    ),
  );

  @override
  Future<Hasil<HasilAutentikasi>> masukGoogle(String idToken) async {
    final r = await LayananApi.loginGoogle(idToken: idToken);
    if (!(r.berhasil && r.data is Map<String, dynamic>)) {
      return Gagal(r.message, kode: r.code);
    }
    try {
      final data = r.data as Map<String, dynamic>;
      final pelanggan = data['pelanggan'] is Map
          ? Map<String, dynamic>.from(data['pelanggan'] as Map)
          : data;
      return Sukses(
        HasilAutentikasi(
          sesi: SesiPengguna(
            pelangganId: pelanggan['id'] as int,
            token: data['token'] as String,
            nama: pelanggan['nama']?.toString() ?? 'Pelanggan',
            email: pelanggan['email']?.toString() ?? '',
            noTelp: pelanggan['no_telp']?.toString(),
            foto: pelanggan['foto']?.toString(),
          ),
          pesan: r.message,
          pelangganBaru: data['pelanggan_baru'] == true,
        ),
      );
    } catch (_) {
      return const Gagal('Respons server tidak dikenali.');
    }
  }

  @override
  Future<Hasil<String>> kirimKodeReset(String email) async {
    final r = await LayananApi.lupaPassword(email);
    return r.berhasil ? Sukses(r.message) : Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<String>> resetPassword({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  }) async {
    final r = await LayananApi.resetPassword(
      email: email,
      kode: kode,
      password: password,
      konfirmasiPassword: konfirmasiPassword,
    );
    return r.berhasil ? Sukses(r.message) : Gagal(r.message, kode: r.code);
  }

  @override
  Future<Hasil<void>> perbaruiProfil({
    required String nama,
    required String noTelp,
  }) async {
    final r = await LayananApi.perbaruiProfil(nama: nama, noTelp: noTelp);
    return r.berhasil
        ? const Sukses<void>(null)
        : Gagal(r.message, kode: r.code);
  }
}

/// Mengambil ID token lewat plugin `google_sign_in`.
class PenyediaTokenGoogleImpl implements PenyediaTokenGoogle {
  const PenyediaTokenGoogleImpl();

  static bool _sudahInit = false;

  @override
  Future<Hasil<String>> ambilIdToken() async {
    try {
      if (!_sudahInit) {
        const serverClientId = String.fromEnvironment(
          'GOOGLE_CLIENT_ID',
          defaultValue:
              '446997829322-tskvcaraau06lmikcfd2phjo0getddjo.apps.googleusercontent.com',
        );
        await GoogleSignIn.instance.initialize(
          serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
        );
        _sudahInit = true;
      }
      final akun = await GoogleSignIn.instance.authenticate();
      final idToken = akun.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const Gagal(
          'Token Google tidak tersedia. Pastikan Google OAuth sudah dikonfigurasi.',
          kode: MasukDenganGoogle.kodeTanpaToken,
        );
      }
      return Sukses(idToken);
    } catch (e) {
      return Gagal('$e', kode: MasukDenganGoogle.kodeBatal);
    }
  }
}
