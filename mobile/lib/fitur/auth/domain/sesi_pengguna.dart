/// Data sesi pelanggan yang sedang masuk.
class SesiPengguna {
  final int pelangganId;
  final String token;
  final String nama;
  final String email;
  final String? noTelp;
  final String? foto;

  const SesiPengguna({
    required this.pelangganId,
    required this.token,
    required this.nama,
    required this.email,
    this.noTelp,
    this.foto,
  });

  SesiPengguna denganProfil({required String nama, required String noTelp}) =>
      SesiPengguna(
        pelangganId: pelangganId,
        token: token,
        nama: nama,
        email: email,
        noTelp: noTelp,
        foto: foto,
      );
}

/// Hasil masuk/daftar yang berhasil.
class HasilAutentikasi {
  final SesiPengguna sesi;

  /// Pesan dari server (mis. "Login berhasil").
  final String pesan;

  /// True bila akun Google baru dibuat (perlu melengkapi profil).
  final bool pelangganBaru;

  const HasilAutentikasi({
    required this.sesi,
    this.pesan = '',
    this.pelangganBaru = false,
  });
}
