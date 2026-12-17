import '../../../../core/hasil.dart';
import '../auth_repository.dart';
import '../sesi_pengguna.dart';

/// Alur Google yang sama untuk layar masuk dan daftar.
class MasukDenganGoogle {
  final AuthRepository _repo;
  final PenyediaTokenGoogle _token;
  const MasukDenganGoogle(this._repo, this._token);

  /// [label] dipakai untuk pesan galat ("Login Google", "Daftar dengan Google").
  Future<Hasil<HasilAutentikasi>> call({required String label}) async {
    final token = await _token.ambilIdToken();
    switch (token) {
      case Gagal(:final pesan, :final kode):
        return Gagal(
          kode == kodeBatal ? '$label dibatalkan atau gagal: $pesan' : pesan,
          kode: kode,
        );
      case Sukses(:final data):
        final hasil = await _repo.masukGoogle(data);
        if (hasil case Gagal(:final pesan, :final kode)) {
          return Gagal(pesan.isNotEmpty ? pesan : '$label gagal.', kode: kode);
        }
        return hasil;
    }
  }

  /// Kode galat: proses Google dibatalkan / melempar pengecualian.
  static const kodeBatal = 'google_batal';

  /// Kode galat: Google tidak mengembalikan token.
  static const kodeTanpaToken = 'google_tanpa_token';
}
