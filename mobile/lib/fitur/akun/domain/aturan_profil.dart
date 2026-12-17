/// Hasil normalisasi form edit profil: kolom null = tidak diubah.
class PerubahanProfil {
  final String? nama;
  final String? email;

  const PerubahanProfil({this.nama, this.email});

  bool get kosong => nama == null && email == null;
}

class AturanProfil {
  AturanProfil._();

  /// Kolom kosong (setelah trim) diabaikan, sisanya disimpan apa adanya.
  static PerubahanProfil normalisasi(String namaMentah, String emailMentah) {
    final nama = namaMentah.trim();
    final email = emailMentah.trim();
    return PerubahanProfil(
      nama: nama.isNotEmpty ? nama : null,
      email: email.isNotEmpty ? email : null,
    );
  }

  /// Huruf inisial avatar: huruf pertama nama (kapital), atau "M" bila kosong.
  static String inisial(String nama) =>
      nama.isNotEmpty ? nama[0].toUpperCase() : 'M';

  static const pesanPasswordWajib = 'Password wajib diisi.';

  /// Konfirmasi hapus akun wajib mengisi password (tidak di-trim).
  static bool passwordTerisi(String password) => password.isNotEmpty;
}
