import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../models/chat.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../../../services/state_chat.dart';
import '../domain/chat_repository.dart';

/// Implementasi memakai [LayananApi] (`/api/chat`) dan [StateChat].
class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl();

  // ---- pembantu parsing ----

  static Map<String, dynamic>? _peta(dynamic data) =>
      data is Map ? Map<String, dynamic>.from(data) : null;

  static List<T> _daftar<T>(dynamic data, T Function(Map<String, dynamic>) buat) =>
      (data is List ? data : const [])
          .whereType<Map>()
          .map((e) => buat(Map<String, dynamic>.from(e)))
          .toList();

  static Gagal<T> _gagal<T>(ApiResponse r) => Gagal<T>(r.message, kode: r.code);

  /// Berhasil dan berisi objek -> model; selain itu gagal dengan pesan server.
  static Hasil<T> _objek<T>(
    ApiResponse r,
    T Function(Map<String, dynamic>) buat,
  ) {
    final peta = _peta(r.data);
    if (r.berhasil && peta != null) return Sukses(buat(peta));
    return _gagal<T>(r);
  }

  /// Berhasil -> model bila ada objek, atau null bila server tak mengirim data.
  static Hasil<T?> _objekOpsional<T>(
    ApiResponse r,
    T Function(Map<String, dynamic>) buat,
  ) {
    if (!r.berhasil) return _gagal<T?>(r);
    final peta = _peta(r.data);
    return Sukses<T?>(peta == null ? null : buat(peta));
  }

  static Hasil<String> _pesan(ApiResponse r) =>
      r.berhasil ? Sukses(r.message) : _gagal<String>(r);

  static Hasil<void> _kosong(ApiResponse r) =>
      r.berhasil ? const Sukses<void>(null) : _gagal<void>(r);

  // ---- state global ----

  @override
  ValueListenable<ProfilChat?> get profilSaya => StateChat.profilSayaNotifier;

  @override
  ValueListenable<int> get belumDibaca => StateChat.belumDibacaNotifier;

  @override
  ValueListenable<int> get permintaanMasuk =>
      StateChat.permintaanMasukNotifier;

  @override
  ValueListenable<int> get versi => StateChat.versiNotifier;

  @override
  int? get percakapanAktifId => StateChat.percakapanAktifId;

  @override
  set percakapanAktifId(int? id) => StateChat.percakapanAktifId = id;

  @override
  Future<ProfilChat?> muatProfilSaya() => StateChat.muatProfilSaya();

  @override
  Future<void> periksaRingkasan() =>
      StateChat.periksa(tampilkanNotifikasi: false);

  // ---- daftar & teman ----

  @override
  Future<Hasil<List<PercakapanChat>>> daftarPercakapan() async {
    final r = await LayananApi.ambilDaftarPercakapan();
    if (!r.berhasil) return _gagal(r);
    return Sukses(_daftar(r.data, PercakapanChat.fromJson));
  }

  @override
  Future<Hasil<List<ProfilChat>>> daftarTeman() async {
    final r = await LayananApi.ambilDaftarTeman();
    if (!r.berhasil) return _gagal(r);
    return Sukses(_daftar(r.data, ProfilChat.fromJson));
  }

  @override
  Future<Hasil<PercakapanChat>> bukaPercakapanPribadi(int temanId) async =>
      _objek(
        await LayananApi.bukaPercakapanPribadi(temanId),
        PercakapanChat.fromJson,
      );

  @override
  Future<Hasil<String>> hapusTeman(int pelangganId) async =>
      _pesan(await LayananApi.hapusTeman(pelangganId));

  @override
  Future<Hasil<ProfilChat>> cariProfil(String kode) async =>
      _objek(await LayananApi.cariProfilChat(kode), ProfilChat.fromJson);

  @override
  Future<Hasil<String>> terimaPermintaan(int permintaanId) async =>
      _pesan(await LayananApi.terimaPermintaanTeman(permintaanId));

  @override
  Future<Hasil<String>> kirimPermintaan(String kodeProfil) async =>
      _pesan(await LayananApi.kirimPermintaanTeman(kodeProfil));

  // ---- grup ----

  @override
  Future<Hasil<PercakapanChat>> buatGrup(
    String nama,
    List<int> anggotaIds,
  ) async => _objek(
    await LayananApi.buatGrupChat(nama, anggotaIds),
    PercakapanChat.fromJson,
  );

  @override
  Future<Hasil<PercakapanChat>> tambahAnggota(
    int grupId,
    List<int> anggotaIds,
  ) async => _objek(
    await LayananApi.tambahAnggotaGrup(grupId, anggotaIds),
    PercakapanChat.fromJson,
  );

  @override
  Future<Hasil<PercakapanChat?>> jadikanAdmin(
    int grupId,
    int anggotaId,
  ) async => _objekOpsional(
    await LayananApi.jadikanAdminGrup(grupId, anggotaId),
    PercakapanChat.fromJson,
  );

  @override
  Future<Hasil<PercakapanChat?>> ubahProfilGrup(
    int grupId, {
    String? nama,
    List<int>? fotoBytes,
    String? fotoNama,
    List<int>? latarBytes,
    String? latarNama,
    bool hapusFoto = false,
    bool hapusLatar = false,
  }) async => _objekOpsional(
    await LayananApi.ubahProfilGrup(
      grupId,
      nama: nama,
      fotoBytes: fotoBytes,
      fotoNama: fotoNama,
      latarBytes: latarBytes,
      latarNama: latarNama,
      hapusFoto: hapusFoto,
      hapusLatar: hapusLatar,
    ),
    PercakapanChat.fromJson,
  );

  @override
  Future<Hasil<void>> keluarGrup(int grupId) async =>
      _kosong(await LayananApi.keluarGrup(grupId));

  // ---- ruang chat ----

  @override
  Future<Hasil<List<PesanChat>>> pesan(
    int percakapanId, {
    int? setelahId,
    int? sebelumId,
  }) async {
    final r = await LayananApi.ambilPesanChat(
      percakapanId,
      setelahId: setelahId,
      sebelumId: sebelumId,
    );
    if (!r.berhasil) return _gagal(r);
    return Sukses(_daftar(r.data, PesanChat.fromJson));
  }

  @override
  Future<Hasil<PercakapanChat>> detail(int percakapanId) async => _objek(
    await LayananApi.ambilDetailPercakapan(percakapanId),
    PercakapanChat.fromJson,
  );

  @override
  Future<Hasil<StatusChat>> status(int percakapanId) async => _objek(
    await LayananApi.ambilStatusChat(percakapanId),
    StatusChat.fromJson,
  );

  @override
  Future<void> kirimMengetik(int percakapanId) async {
    await LayananApi.kirimMengetikChat(percakapanId);
  }

  @override
  Future<Hasil<PesanChat?>> kirimPesan(
    int percakapanId,
    String isi, {
    String jenis = 'teks',
    int? produkId,
    int? balasId,
    List<int> tagIds = const [],
  }) async => _objekOpsional(
    await LayananApi.kirimPesanChat(
      percakapanId,
      isi,
      jenis: jenis,
      produkId: produkId,
      balasId: balasId,
      tagIds: tagIds,
    ),
    PesanChat.fromJson,
  );

  @override
  Future<Hasil<PesanChat?>> kirimLampiran(
    int percakapanId, {
    required String jenis,
    required List<int> bytes,
    required String filename,
    String? isi,
    int? balasId,
  }) async => _objekOpsional(
    await LayananApi.kirimLampiranChat(
      percakapanId,
      jenis: jenis,
      bytes: bytes,
      filename: filename,
      isi: isi,
      balasId: balasId,
    ),
    PesanChat.fromJson,
  );

  @override
  Future<Hasil<void>> hapusPesan(int percakapanId, int pesanId) async =>
      _kosong(await LayananApi.hapusPesanChat(percakapanId, pesanId));

  @override
  Future<List<Produk>> daftarProduk() async {
    final r = await LayananApi.ambilProduk();
    return _daftar(r.data, Produk.fromJson);
  }
}
