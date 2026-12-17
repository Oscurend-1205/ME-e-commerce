import '../../../../core/hasil.dart';
import '../akun_repository.dart';
import '../penyedia_foto.dart';

sealed class HasilUbahFoto {
  const HasilUbahFoto();
}

/// Izin kamera/galeri tidak diberikan.
class IzinFotoDitolak extends HasilUbahFoto {
  final SumberFoto sumber;
  final bool permanen;
  const IzinFotoDitolak(this.sumber, {required this.permanen});
}

/// Pengguna menutup pemilih tanpa memilih foto.
class PemilihanFotoBatal extends HasilUbahFoto {
  const PemilihanFotoBatal();
}

/// Foto terunggah. [url] null bila server tidak mengirim URL baru.
class FotoProfilTerunggah extends HasilUbahFoto {
  final String? url;
  const FotoProfilTerunggah(this.url);
}

/// Unggah ditolak/gagal; [pesan] boleh kosong.
class UnggahFotoGagal extends HasilUbahFoto {
  final String pesan;
  const UnggahFotoGagal(this.pesan);
}

/// Izin -> pilih foto -> unggah. [saatMengunggah] dipanggil tepat sebelum
/// unggah dimulai (untuk indikator "mengunggah"). Bila [masihAktif] false
/// setelah pemilihan (layar sudah ditutup), proses dihentikan tanpa unggah.
class UbahFotoProfil {
  final AkunRepository _repo;
  final PenyediaFoto _foto;
  const UbahFotoProfil(this._repo, this._foto);

  Future<HasilUbahFoto> call(
    SumberFoto sumber, {
    void Function()? saatMengunggah,
    bool Function()? masihAktif,
  }) async {
    final izin = await _foto.pastikanIzin(sumber);
    if (izin != StatusIzinFoto.diberikan) {
      return IzinFotoDitolak(
        sumber,
        permanen: izin == StatusIzinFoto.ditolakPermanen,
      );
    }
    final path = await _foto.pilihFoto(sumber);
    if (path == null || !(masihAktif?.call() ?? true)) {
      return const PemilihanFotoBatal();
    }

    saatMengunggah?.call();
    final hasil = await _repo.unggahFotoProfil(path);
    return switch (hasil) {
      Sukses(:final data) => FotoProfilTerunggah(data),
      Gagal(:final pesan) => UnggahFotoGagal(pesan),
    };
  }
}

