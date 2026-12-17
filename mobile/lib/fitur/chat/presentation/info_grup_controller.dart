import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../domain/chat_repository.dart';
import '../domain/pemilih_berkas_chat.dart';
import '../domain/usecases/kelola_grup.dart';
import '../domain/usecases/muat_pesan_chat.dart';

/// Status layar Info grup: anggota, profil grup (admin), dan keluar grup.
class InfoGrupController extends ChangeNotifier {
  final ChatRepository _repo;
  final PemilihBerkasChat _pemilih;
  final MuatDetailPercakapan _detail;
  final UbahProfilGrup _ubahProfil;
  final JadikanAdminGrup _jadikanAdmin;
  final KeluarGrup _keluar;

  InfoGrupController({
    required this.grup,
    required ChatRepository repo,
    required PemilihBerkasChat pemilih,
  }) : _repo = repo,
       _pemilih = pemilih,
       _detail = MuatDetailPercakapan(repo),
       _ubahProfil = UbahProfilGrup(repo),
       _jadikanAdmin = JadikanAdminGrup(repo),
       _keluar = KeluarGrup(repo);

  PercakapanChat grup;
  int? sayaId;
  bool menyimpan = false;
  bool _dibuang = false;

  void _beri() {
    if (!_dibuang) notifyListeners();
  }

  void mulai() {
    muat();
    _repo.muatProfilSaya().then((p) {
      if (_dibuang) return;
      sayaId = p?.id;
      _beri();
    });
  }

  Future<void> muat() async {
    final r = await _detail(grup.id);
    if (_dibuang || r is! Sukses<PercakapanChat>) return;
    grup = r.data;
    _beri();
  }

  void ganti(PercakapanChat baru) {
    grup = baru;
    _beri();
  }

  /// Pesan untuk ditampilkan; null bila diabaikan/layar sudah ditutup.
  Future<String?> simpanProfil({
    String? nama,
    BerkasChat? foto,
    BerkasChat? latar,
    bool hapusFoto = false,
    bool hapusLatar = false,
  }) async {
    if (menyimpan) return null;
    menyimpan = true;
    _beri();
    final r = await _ubahProfil(
      grup.id,
      nama: nama,
      fotoBytes: foto?.bytes,
      fotoNama: foto?.nama,
      latarBytes: latar?.bytes,
      latarNama: latar?.nama,
      hapusFoto: hapusFoto,
      hapusLatar: hapusLatar,
    );
    if (_dibuang) return null;
    menyimpan = false;
    if (r is Sukses<PercakapanChat?> && r.data != null) grup = r.data!;
    _beri();
    return switch (r) {
      Sukses() => 'Profil grup diperbarui.',
      Gagal(:final pesan) => pesan,
    };
  }

  Future<String?> pilihGambar({required bool latar}) async {
    final berkas = await _pemilih.pilihGambarGrup(latar: latar);
    if (berkas == null || _dibuang) return null;
    return simpanProfil(
      foto: latar ? null : berkas,
      latar: latar ? berkas : null,
    );
  }

  Future<String?> jadikanAdmin(ProfilChat a) async {
    final r = await _jadikanAdmin(grup.id, a.id);
    if (_dibuang) return null;
    if (r is Sukses<PercakapanChat?> && r.data != null) {
      grup = r.data!;
      _beri();
    }
    return switch (r) {
      Sukses() => '${a.nama} kini admin.',
      Gagal(:final pesan) => pesan,
    };
  }

  /// Kontak teman untuk dipilih sebagai anggota baru (kosong bila gagal).
  Future<List<ProfilChat>> muatTeman() async {
    final r = await _repo.daftarTeman();
    return r is Sukses<List<ProfilChat>> ? r.data : const [];
  }

  Future<Hasil<void>> keluar() => _keluar(grup.id);

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
