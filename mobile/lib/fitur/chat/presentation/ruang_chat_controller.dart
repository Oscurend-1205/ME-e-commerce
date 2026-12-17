import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../models/produk.dart';
import '../domain/aturan_chat.dart';
import '../domain/chat_repository.dart';
import '../domain/pemilih_berkas_chat.dart';
import '../domain/usecases/kelola_pesan.dart';
import '../domain/usecases/kirim_lampiran_chat.dart';
import '../domain/usecases/kirim_pesan_chat.dart';
import '../domain/usecases/muat_pesan_chat.dart';

/// Status ruang obrolan: pesan, polling (1,2 detik), status mengetik/dibaca,
/// balasan, tag, dan pengiriman teks/lampiran/produk.
class RuangChatController extends ChangeNotifier {
  final ChatRepository _repo;
  final PemilihBerkasChat _pemilih;
  final MuatPesanChat _muatPesan;
  final MuatStatusChat _muatStatus;
  final MuatDetailPercakapan _muatDetail;
  final KirimPesanChat _kirimPesan;
  final KirimLampiranChat _kirimLampiran;
  final HapusPesanChat _hapusPesan;
  final KirimMengetikChat _kirimMengetik;
  final MuatProdukChat _muatProduk;
  final Duration? _intervalPolling;

  /// Dipanggil saat ada galat yang perlu ditampilkan ke pengguna.
  void Function(String pesan)? onGalat;

  RuangChatController({
    required this.percakapan,
    required ChatRepository repo,
    required PemilihBerkasChat pemilih,
    Duration? intervalPolling = const Duration(milliseconds: 1200),
  }) : _repo = repo,
       _pemilih = pemilih,
       _intervalPolling = intervalPolling,
       _muatPesan = MuatPesanChat(repo),
       _muatStatus = MuatStatusChat(repo),
       _muatDetail = MuatDetailPercakapan(repo),
       _kirimPesan = KirimPesanChat(repo),
       _kirimLampiran = KirimLampiranChat(repo),
       _hapusPesan = HapusPesanChat(repo),
       _kirimMengetik = KirimMengetikChat(repo),
       _muatProduk = MuatProdukChat(repo);

  PercakapanChat percakapan;
  final List<PesanChat> pesan = [];
  bool memuat = true;
  bool mengirim = false;
  StatusChat status = const StatusChat();
  PesanChat? balas;
  String? kueriTag;
  int? sayaId;

  final Map<int, String> _tagDipilih = {};
  Timer? _timer;
  bool _memuatLama = false;
  bool _sedangPolling = false;
  bool _habis = false;
  bool _sedangStatus = false;
  DateTime _terakhirMengetik = DateTime.fromMillisecondsSinceEpoch(0);
  bool _dibuang = false;

  int get idTerakhir => AturanChat.idTerakhir(pesan);
  List<ProfilChat> get kandidatTag =>
      AturanChat.kandidatTag(percakapan, kueriTag, sayaId);
  String? get teksMengetik =>
      AturanChat.teksMengetik(status, grup: percakapan.grup);
  int statusKirim(PesanChat p) => AturanChat.statusKirim(p, status);
  bool bolehHapus(PesanChat p) => AturanChat.bolehHapus(p, percakapan);

  void _beri() {
    if (!_dibuang) notifyListeners();
  }

  void _galat(String pesan) {
    if (!_dibuang) onGalat?.call(pesan);
  }

  /// Mulai: tandai percakapan aktif, muat pesan awal, jalankan polling.
  void mulai() {
    _repo.percakapanAktifId = percakapan.id;
    _muatAwal();
    _repo.muatProfilSaya().then((p) {
      if (!_dibuang) sayaId = p?.id;
    });
    final interval = _intervalPolling;
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) {
        muatBaru();
        muatStatus();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_repo.percakapanAktifId == percakapan.id) {
      _repo.percakapanAktifId = null;
    }
    _repo.periksaRingkasan();
    _dibuang = true;
    super.dispose();
  }

  Future<void> _muatAwal() async {
    final r = await _muatPesan(percakapan.id);
    if (_dibuang) return;
    memuat = false;
    if (r is Sukses<List<PesanChat>>) {
      pesan
        ..clear()
        ..addAll(r.data);
      _habis = r.data.length < MuatPesanChat.ukuranHalaman;
    }
    _beri();
    if (percakapan.grup) muatDetail();
  }

  Future<void> muatBaru() async {
    if (memuat || _sedangPolling) return;
    _sedangPolling = true;
    try {
      final r = await _muatPesan(percakapan.id, setelahId: idTerakhir);
      if (_dibuang || r is! Sukses<List<PesanChat>>) return;
      final baru = AturanChat.pesanBaru(pesan, r.data);
      if (baru.isEmpty) return;
      pesan.addAll(baru);
      _beri();
      if (percakapan.grup && baru.any((p) => p.sistem)) muatDetail();
    } finally {
      _sedangPolling = false;
    }
  }

  Future<void> muatLama() async {
    if (_memuatLama || _habis || pesan.isEmpty) return;
    _memuatLama = true;
    final r = await _muatPesan(percakapan.id, sebelumId: pesan.first.id);
    _memuatLama = false;
    if (_dibuang || r is! Sukses<List<PesanChat>>) return;
    pesan.insertAll(0, r.data);
    _habis = r.data.length < MuatPesanChat.ukuranHalaman;
    _beri();
  }

  Future<void> muatDetail() async {
    final r = await _muatDetail(percakapan.id);
    if (_dibuang || r is! Sukses<PercakapanChat>) return;
    percakapan = r.data;
    _beri();
  }

  Future<void> muatStatus() async {
    if (memuat || _sedangStatus) return;
    _sedangStatus = true;
    try {
      final r = await _muatStatus(percakapan.id);
      if (_dibuang || r is! Sukses<StatusChat>) return;
      final baru = r.data;
      if (!AturanChat.statusBerubah(pesan, status, baru)) return;
      status = baru;
      for (var i = 0; i < pesan.length; i++) {
        final p = pesan[i];
        if (!p.dihapus && baru.dihapusIds.contains(p.id)) {
          pesan[i] = p.tandaiDihapus();
        }
      }
      _beri();
    } finally {
      _sedangStatus = false;
    }
  }

  // ------------------------------------------------------- mengetik & tag

  /// Dipanggil saat isi/kursor kolom input berubah.
  void saatInputBerubah(String teks, int kursor) {
    if (teks.trim().isNotEmpty &&
        DateTime.now().difference(_terakhirMengetik) >
            const Duration(seconds: 3)) {
      _terakhirMengetik = DateTime.now();
      unawaited(_kirimMengetik(percakapan.id));
    }
    final kueri = AturanChat.kueriTag(teks, kursor, grup: percakapan.grup);
    if (kueri != kueriTag) {
      kueriTag = kueri;
      _beri();
    }
  }

  /// Pilih tag anggota; kembalikan teks/kursor baru bagi kolom input.
  ({String teks, int kursor})? pilihTag(ProfilChat a, String teks, int kursor) {
    final hasil = AturanChat.sisipTag(teks, kursor, a.nama);
    if (hasil == null) return null;
    _tagDipilih[a.id] = a.nama;
    return hasil;
  }

  // ------------------------------------------------------- balas & hapus

  /// true bila balasan dipasang (UI lalu memfokuskan kolom input).
  bool balasPesan(PesanChat p) {
    if (p.sistem || p.dihapus || p.sedangDikirim) return false;
    balas = p;
    _beri();
    return true;
  }

  void batalkanBalasan() {
    balas = null;
    _beri();
  }

  /// ID pesan yang dibalas untuk lampiran; sekaligus menutup bilah balasan.
  int? _ambilBalasId() {
    final id = balas?.id;
    if (balas != null) {
      balas = null;
      _beri();
    }
    return id;
  }

  Future<void> hapusPesan(PesanChat p) async {
    void tandai(PesanChat Function(PesanChat) f) {
      final i = pesan.indexWhere((e) => e.id == p.id);
      if (i >= 0) pesan[i] = f(pesan[i]);
      _beri();
    }

    tandai((e) => e.tandaiDihapus());
    final r = await _hapusPesan(percakapan.id, p.id);
    if (_dibuang) return;
    if (r is Gagal<void>) {
      tandai((_) => p);
      _galat(r.pesan);
    }
  }

  // ------------------------------------------------------------------ kirim

  /// Kirim teks [isi] (sudah dipangkas, tak kosong). Mengembalikan false bila
  /// gagal sehingga UI mengembalikan teks ke kolom input.
  Future<bool> kirimTeks(String isi) async {
    final balasan = balas;
    final tag = AturanChat.tagTerpakai(isi, _tagDipilih);
    final sementara = AturanChat.sementaraTeks(
      percakapanId: percakapan.id,
      isi: isi,
      balas: balasan,
      tag: tag,
    );
    mengirim = true;
    pesan.add(sementara);
    balas = null;
    _tagDipilih.clear();
    _beri();

    final r = await _kirimPesan.teks(
      percakapan.id,
      isi,
      balasId: balasan?.id,
      tagIds: tag.keys.toList(),
    );
    if (_dibuang) return true;
    mengirim = false;
    pesan.remove(sementara);
    final terkirim = r is Sukses<PesanChat?> ? r.data : null;
    if (terkirim != null) {
      _tambahTerkirim(terkirim);
    } else {
      balas = balasan;
      _tagDipilih.addAll(tag);
    }
    _beri();
    if (r is Gagal<PesanChat?>) {
      _galat(r.pesan);
      return false;
    }
    return true;
  }

  void _tambahTerkirim(PesanChat? terkirim) {
    if (terkirim != null && !pesan.any((p) => p.id == terkirim.id)) {
      pesan.add(terkirim);
    }
  }

  void _selesaiLampiran(PesanChat sementara, Hasil<PesanChat?> r) {
    pesan.remove(sementara);
    if (r is Sukses<PesanChat?>) _tambahTerkirim(r.data);
    _beri();
    if (r is Gagal<PesanChat?>) _galat(r.pesan);
  }

  Future<void> kirimFoto(SumberFoto sumber) async {
    final berkas = await _pemilih.pilihFoto(sumber);
    if (berkas == null || _dibuang) return;
    final sementara = AturanChat.sementaraFoto(percakapan.id);
    pesan.add(sementara);
    _beri();
    final r = await _kirimLampiran.foto(
      percakapan.id,
      berkas,
      balasId: _ambilBalasId(),
    );
    if (_dibuang) return;
    _selesaiLampiran(sementara, r);
  }

  Future<void> kirimDokumen() async {
    final dipilih = await _pemilih.pilihDokumen();
    if (dipilih == null || _dibuang) return;
    if (dipilih is Gagal<BerkasChat>) {
      _galat(dipilih.pesan);
      return;
    }
    final berkas = (dipilih as Sukses<BerkasChat>).data;
    final sementara = AturanChat.sementaraDokumen(
      percakapan.id,
      berkas.nama,
      berkas.bytes.length,
    );
    pesan.add(sementara);
    _beri();
    final r = await _kirimLampiran.dokumen(
      percakapan.id,
      berkas,
      balasId: _ambilBalasId(),
    );
    if (_dibuang) return;
    _selesaiLampiran(sementara, r);
  }

  /// Daftar produk katalog untuk dipilih (kosong bila gagal).
  Future<List<Produk>> muatProduk() => _muatProduk();

  Future<void> kirimProduk(Produk produk) async {
    final sementara = AturanChat.sementaraProduk(percakapan.id, produk);
    pesan.add(sementara);
    _beri();
    final r = await _kirimPesan.produk(percakapan.id, produk);
    if (_dibuang) return;
    _selesaiLampiran(sementara, r);
  }
}
