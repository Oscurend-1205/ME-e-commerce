import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme.dart';
import '../domain/auth_repository.dart';
import '../domain/sesi_pengguna.dart';
import '../domain/usecases/daftar_akun.dart';
import '../domain/usecases/masuk_dengan_email.dart';
import '../domain/usecases/masuk_dengan_google.dart';
import 'auth_controller.dart';
import 'halaman_lengkapi_profil_google.dart';

/// Menyimpan sesi ke state global aplikasi.
void simpanSesiKeStatePengguna(SesiPengguna s) => StatePengguna.setLoggedIn(
  pelangganId: s.pelangganId,
  token: s.token,
  nama: s.nama,
  email: s.email,
  noTelp: s.noTelp,
  foto: s.foto,
);

/// Merangkai [AuthController] dengan repositori dan state aplikasi.
AuthController buatAuthController(
  AuthRepository repo,
  PenyediaTokenGoogle google,
) => AuthController(
  masuk: MasukDenganEmail(repo),
  daftar: DaftarAkun(repo),
  google: MasukDenganGoogle(repo, google),
  simpanSesi: simpanSesiKeStatePengguna,
  sinkronkanTas: StatePengguna.sinkronkanKeranjang,
);

/// Lanjutan bersama layar masuk/daftar setelah alur Google selesai:
/// akun baru → lengkapi profil → tutup layar; gagal → snackbar.
Future<void> selesaikanMasukGoogle(
  BuildContext context,
  Hasil<HasilAutentikasi> hasil,
) async {
  switch (hasil) {
    case Gagal(:final pesan):
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
    case Sukses(:final data):
      if (data.pelangganBaru) {
        final s = data.sesi;
        await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => HalamanLengkapiProfilGoogle(
              pelangganId: s.pelangganId,
              token: s.token,
              namaAwal: s.nama,
              email: s.email,
              noTelpAwal: s.noTelp,
              foto: s.foto,
            ),
          ),
        );
        if (!context.mounted) return;
      }
      Navigator.pop(context, true);
  }
}
