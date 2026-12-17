import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../models/produk.dart';

/// Kontrak data fitur chat (teman, percakapan, pesan, grup).
abstract class ChatRepository {
  // ---- state global (badge, profil saya) ----
  ValueListenable<ProfilChat?> get profilSaya;
  ValueListenable<int> get belumDibaca;
  ValueListenable<int> get permintaanMasuk;

  /// Naik setiap ada perubahan ringkasan, agar layar daftar ikut menyegarkan.
  ValueListenable<int> get versi;

  /// Percakapan yang sedang dibuka (notifikasi pesannya tidak ditampilkan).
  int? get percakapanAktifId;
  set percakapanAktifId(int? id);

  Future<ProfilChat?> muatProfilSaya();

  /// Periksa ringkasan chat tanpa menampilkan notifikasi lokal.
  Future<void> periksaRingkasan();

  // ---- daftar & teman ----
  Future<Hasil<List<PercakapanChat>>> daftarPercakapan();
  Future<Hasil<List<ProfilChat>>> daftarTeman();
  Future<Hasil<PercakapanChat>> bukaPercakapanPribadi(int temanId);

  /// Sukses membawa pesan dari server (ditampilkan apa adanya).
  Future<Hasil<String>> hapusTeman(int pelangganId);
  Future<Hasil<ProfilChat>> cariProfil(String kode);
  Future<Hasil<String>> terimaPermintaan(int permintaanId);
  Future<Hasil<String>> kirimPermintaan(String kodeProfil);

  // ---- grup ----
  Future<Hasil<PercakapanChat>> buatGrup(String nama, List<int> anggotaIds);
  Future<Hasil<PercakapanChat>> tambahAnggota(int grupId, List<int> anggotaIds);

  /// Sukses dengan `null` bila server berhasil tetapi tak mengirim data percakapan.
  Future<Hasil<PercakapanChat?>> jadikanAdmin(int grupId, int anggotaId);
  Future<Hasil<PercakapanChat?>> ubahProfilGrup(
    int grupId, {
    String? nama,
    List<int>? fotoBytes,
    String? fotoNama,
    List<int>? latarBytes,
    String? latarNama,
    bool hapusFoto = false,
    bool hapusLatar = false,
  });
  Future<Hasil<void>> keluarGrup(int grupId);

  // ---- ruang chat ----
  Future<Hasil<List<PesanChat>>> pesan(
    int percakapanId, {
    int? setelahId,
    int? sebelumId,
  });
  Future<Hasil<PercakapanChat>> detail(int percakapanId);
  Future<Hasil<StatusChat>> status(int percakapanId);
  Future<void> kirimMengetik(int percakapanId);

  /// Sukses dengan `null` bila server berhasil tetapi tak mengirim data pesan.
  Future<Hasil<PesanChat?>> kirimPesan(
    int percakapanId,
    String isi, {
    String jenis = 'teks',
    int? produkId,
    int? balasId,
    List<int> tagIds = const [],
  });
  Future<Hasil<PesanChat?>> kirimLampiran(
    int percakapanId, {
    required String jenis,
    required List<int> bytes,
    required String filename,
    String? isi,
    int? balasId,
  });
  Future<Hasil<void>> hapusPesan(int percakapanId, int pesanId);

  /// Daftar produk katalog untuk dibagikan (kosong bila gagal).
  Future<List<Produk>> daftarProduk();
}
