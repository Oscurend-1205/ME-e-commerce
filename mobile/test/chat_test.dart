import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/chat/domain/aturan_chat.dart';
import 'package:fashion_store/fitur/chat/domain/chat_repository.dart';
import 'package:fashion_store/fitur/chat/domain/pemilih_berkas_chat.dart';
import 'package:fashion_store/fitur/chat/domain/usecases/kelola_teman.dart';
import 'package:fashion_store/fitur/chat/domain/usecases/simpan_grup.dart';
import 'package:fashion_store/fitur/chat/presentation/daftar_chat_controller.dart';
import 'package:fashion_store/fitur/chat/presentation/info_grup_controller.dart';
import 'package:fashion_store/fitur/chat/presentation/pilih_teman_controller.dart';
import 'package:fashion_store/fitur/chat/presentation/ruang_chat_controller.dart';
import 'package:fashion_store/fitur/chat/presentation/tambah_teman_controller.dart';
import 'package:fashion_store/models/chat.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

ProfilChat _profil(
  int id, {
  String nama = 'Ani',
  String? status,
  int? permintaanId,
}) => ProfilChat(
  id: id,
  kodeProfil: 'ME$id',
  nama: nama,
  status: status,
  permintaanId: permintaanId,
);

PercakapanChat _percakapan(
  int id, {
  String tipe = 'pribadi',
  String nama = 'Budi',
  List<ProfilChat> anggota = const [],
  String? peranSaya,
  String? pesanTerakhir,
  bool milikSaya = false,
  String? pengirim,
}) => PercakapanChat(
  id: id,
  tipe: tipe,
  nama: nama,
  anggota: anggota,
  peranSaya: peranSaya,
  pesanTerakhir: pesanTerakhir,
  pesanTerakhirMilikSaya: milikSaya,
  pengirimTerakhir: pengirim,
  jumlahAnggota: anggota.length,
);

PesanChat _pesan(
  int id, {
  bool milikSaya = false,
  bool sistem = false,
  bool dikirim = false,
  bool dihapus = false,
  String isi = 'halo',
}) => PesanChat(
  id: id,
  percakapanId: 1,
  jenis: sistem ? 'sistem' : 'teks',
  isi: isi,
  milikSaya: milikSaya,
  sedangDikirim: dikirim,
  dihapus: dihapus,
);

class _RepoChat implements ChatRepository {
  final ValueNotifier<ProfilChat?> _profil0 = ValueNotifier(_profil(99));
  final ValueNotifier<int> _belum = ValueNotifier(0);
  final ValueNotifier<int> _masuk = ValueNotifier(0);
  final ValueNotifier<int> _versi = ValueNotifier(0);

  @override
  int? percakapanAktifId;

  int periksa = 0;
  List<PercakapanChat> percakapan = [];
  List<ProfilChat> teman = [];
  Hasil<List<PercakapanChat>>? hasilPercakapan;
  Hasil<PesanChat?> hasilKirim = Sukses(_pesan(500, milikSaya: true));
  Hasil<void> hasilHapus = const Sukses<void>(null);
  Hasil<List<PesanChat>> hasilPesan = const Sukses([]);
  Hasil<StatusChat> hasilStatus = const Sukses(StatusChat());
  Hasil<ProfilChat> hasilCari = Sukses(_profil(7));
  Hasil<PercakapanChat> hasilGrup = Sukses(_percakapan(9, tipe: 'grup'));
  Hasil<PercakapanChat>? hasilDetail;
  final List<String> panggilan = [];
  final List<int> mengetik = [];
  String? teksTerakhir;
  int? balasTerakhir;
  List<int> tagTerakhir = [];

  @override
  ValueListenable<ProfilChat?> get profilSaya => _profil0;
  @override
  ValueListenable<int> get belumDibaca => _belum;
  @override
  ValueListenable<int> get permintaanMasuk => _masuk;
  @override
  ValueListenable<int> get versi => _versi;

  void naikkanVersi() => _versi.value++;

  @override
  Future<ProfilChat?> muatProfilSaya() async => _profil0.value;

  @override
  Future<void> periksaRingkasan() async => periksa++;

  @override
  Future<Hasil<List<PercakapanChat>>> daftarPercakapan() async =>
      hasilPercakapan ?? Sukses(percakapan);

  @override
  Future<Hasil<List<ProfilChat>>> daftarTeman() async => Sukses(teman);

  @override
  Future<Hasil<PercakapanChat>> bukaPercakapanPribadi(int temanId) async =>
      Sukses(_percakapan(temanId));

  @override
  Future<Hasil<String>> hapusTeman(int pelangganId) async {
    panggilan.add('hapusTeman:$pelangganId');
    return const Sukses('Teman dihapus.');
  }

  @override
  Future<Hasil<ProfilChat>> cariProfil(String kode) async => hasilCari;

  @override
  Future<Hasil<String>> terimaPermintaan(int permintaanId) async {
    panggilan.add('terima:$permintaanId');
    return const Sukses('Diterima.');
  }

  @override
  Future<Hasil<String>> kirimPermintaan(String kodeProfil) async {
    panggilan.add('kirim:$kodeProfil');
    return const Sukses('Terkirim.');
  }

  @override
  Future<Hasil<PercakapanChat>> buatGrup(
    String nama,
    List<int> anggotaIds,
  ) async {
    panggilan.add('buatGrup:$nama:${anggotaIds.join(',')}');
    return hasilGrup;
  }

  @override
  Future<Hasil<PercakapanChat>> tambahAnggota(
    int grupId,
    List<int> anggotaIds,
  ) async {
    panggilan.add('tambah:$grupId:${anggotaIds.join(',')}');
    return hasilGrup;
  }

  Hasil<PercakapanChat?> hasilAdmin = Sukses(null);

  @override
  Future<Hasil<PercakapanChat?>> jadikanAdmin(int g, int a) async => hasilAdmin;

  Hasil<PercakapanChat?> hasilProfilGrup = Sukses(null);
  String? namaProfilGrup;
  List<int>? fotoProfilGrup;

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
  }) async {
    namaProfilGrup = nama;
    fotoProfilGrup = fotoBytes;
    return hasilProfilGrup;
  }

  @override
  Future<Hasil<void>> keluarGrup(int grupId) async => const Sukses<void>(null);

  @override
  Future<Hasil<List<PesanChat>>> pesan(
    int percakapanId, {
    int? setelahId,
    int? sebelumId,
  }) async {
    panggilan.add('pesan:${setelahId ?? ''}:${sebelumId ?? ''}');
    return hasilPesan;
  }

  @override
  Future<Hasil<PercakapanChat>> detail(int percakapanId) async =>
      hasilDetail ??
      Sukses(_percakapan(percakapanId, tipe: 'grup', nama: 'Detail'));

  @override
  Future<Hasil<StatusChat>> status(int percakapanId) async => hasilStatus;

  @override
  Future<void> kirimMengetik(int percakapanId) async =>
      mengetik.add(percakapanId);

  @override
  Future<Hasil<PesanChat?>> kirimPesan(
    int percakapanId,
    String isi, {
    String jenis = 'teks',
    int? produkId,
    int? balasId,
    List<int> tagIds = const [],
  }) async {
    teksTerakhir = isi;
    balasTerakhir = balasId;
    tagTerakhir = tagIds;
    panggilan.add('kirim:$jenis');
    return hasilKirim;
  }

  @override
  Future<Hasil<PesanChat?>> kirimLampiran(
    int percakapanId, {
    required String jenis,
    required List<int> bytes,
    required String filename,
    String? isi,
    int? balasId,
  }) async {
    panggilan.add('lampiran:$jenis:$filename');
    return hasilKirim;
  }

  @override
  Future<Hasil<void>> hapusPesan(int percakapanId, int pesanId) async =>
      hasilHapus;

  @override
  Future<List<Produk>> daftarProduk() async => const [];
}

class _Pemilih implements PemilihBerkasChat {
  BerkasChat? foto;
  Hasil<BerkasChat>? dokumen;
  BerkasChat? gambarGrup;

  @override
  Future<BerkasChat?> pilihFoto(SumberFoto sumber) async => foto;

  @override
  Future<Hasil<BerkasChat>?> pilihDokumen() async => dokumen;

  @override
  Future<BerkasChat?> pilihGambarGrup({required bool latar}) async =>
      gambarGrup;
}

void main() {
  group('AturanChat', () {
    test('formatWaktuChat: hari ini, kemarin, tanggal lama, null', () {
      final sekarang = DateTime(2026, 3, 12, 15, 0);
      expect(formatWaktuChat(null), '');
      expect(
        formatWaktuChat(DateTime(2026, 3, 12, 9, 5), sekarang: sekarang),
        '09:05',
      );
      expect(
        formatWaktuChat(DateTime(2026, 3, 11, 23, 0), sekarang: sekarang),
        'Kemarin',
      );
      expect(
        formatWaktuChat(DateTime(2026, 3, 1), sekarang: sekarang),
        '01/03',
      );
    });

    test('pratinjau: kosong, milik saya, pengirim grup', () {
      expect(AturanChat.pratinjau(_percakapan(1)), 'Mulai obrolan');
      expect(
        AturanChat.pratinjau(
          _percakapan(1, tipe: 'grup', anggota: [_profil(1), _profil(2)]),
        ),
        '2 anggota',
      );
      expect(
        AturanChat.pratinjau(
          _percakapan(1, pesanTerakhir: 'hi', milikSaya: true),
        ),
        'Anda: hi',
      );
      expect(
        AturanChat.pratinjau(
          _percakapan(1, tipe: 'grup', pesanTerakhir: 'hi', pengirim: 'Ani'),
        ),
        'Ani: hi',
      );
      expect(AturanChat.pratinjau(_percakapan(1, pesanTerakhir: 'hi')), 'hi');
    });

    test('galatFormGrup: pilih teman mengalahkan nama', () {
      expect(
        AturanChat.galatFormGrup(modeTambah: false, nama: '', jumlahDipilih: 0),
        'Pilih minimal satu teman.',
      );
      expect(
        AturanChat.galatFormGrup(
          modeTambah: false,
          nama: ' ',
          jumlahDipilih: 1,
        ),
        'Isi nama grup terlebih dahulu.',
      );
      expect(
        AturanChat.galatFormGrup(modeTambah: true, nama: '', jumlahDipilih: 1),
        isNull,
      );
    });

    test('tombolPermintaan per status', () {
      expect(AturanChat.tombolPermintaan('diri_sendiri').aktif, isFalse);
      expect(AturanChat.tombolPermintaan('teman').label, 'SUDAH BERTEMAN');
      expect(
        AturanChat.tombolPermintaan('menunggu_konfirmasi').label,
        'MENUNGGU KONFIRMASI',
      );
      expect(
        AturanChat.tombolPermintaan('meminta_pertemanan').label,
        'TERIMA PERMINTAAN',
      );
      expect(AturanChat.tombolPermintaan(null).label, 'TAMBAH TEMAN');
      expect(AturanChat.tombolPermintaan('belum_berteman').aktif, isTrue);
    });

    test(
      'idTerakhir mengabaikan pesan sementara; pesanBaru menyaring duplikat',
      () {
        final ada = [_pesan(3), _pesan(-5, dikirim: true), _pesan(8)];
        expect(AturanChat.idTerakhir(ada), 8);
        expect(AturanChat.idTerakhir(const []), 0);
        final baru = AturanChat.pesanBaru(ada, [_pesan(8), _pesan(9)]);
        expect(baru.map((p) => p.id), [9]);
      },
    );

    test('statusKirim & teksMengetik', () {
      const s = StatusChat(diterimaSemuaId: 5, dibacaSemuaId: 3);
      expect(AturanChat.statusKirim(_pesan(1, dikirim: true), s), 0);
      expect(AturanChat.statusKirim(_pesan(3), s), 3);
      expect(AturanChat.statusKirim(_pesan(5), s), 2);
      expect(AturanChat.statusKirim(_pesan(6), s), 1);

      const m = StatusChat(
        mengetik: [
          TagChat(id: 1, nama: 'Ani'),
          TagChat(id: 2, nama: 'Budi'),
        ],
      );
      expect(
        AturanChat.teksMengetik(m, grup: true),
        'Ani, Budi sedang mengetik…',
      );
      expect(AturanChat.teksMengetik(m, grup: false), 'sedang mengetik…');
      expect(AturanChat.teksMengetik(const StatusChat(), grup: true), isNull);
    });

    test('statusBerubah: id, mengetik, dan pesan baru terhapus', () {
      const lama = StatusChat(diterimaSemuaId: 1);
      expect(AturanChat.statusBerubah([_pesan(1)], lama, lama), isFalse);
      expect(
        AturanChat.statusBerubah(
          [_pesan(1)],
          lama,
          const StatusChat(diterimaSemuaId: 2),
        ),
        isTrue,
      );
      expect(
        AturanChat.statusBerubah(
          [_pesan(1)],
          lama,
          const StatusChat(diterimaSemuaId: 1, dihapusIds: {1}),
        ),
        isTrue,
      );
      expect(
        AturanChat.statusBerubah(
          [_pesan(1, dihapus: true)],
          lama,
          const StatusChat(diterimaSemuaId: 1, dihapusIds: {1}),
        ),
        isFalse,
      );
    });

    test('kueriTag hanya untuk grup dan setelah @', () {
      expect(AturanChat.kueriTag('hai @an', 7, grup: true), 'an');
      expect(AturanChat.kueriTag('hai @', 5, grup: true), '');
      expect(AturanChat.kueriTag('hai @an', 7, grup: false), isNull);
      expect(AturanChat.kueriTag('hai an', 6, grup: true), isNull);
      expect(AturanChat.kueriTag('hai', -1, grup: true), isNull);
      expect(AturanChat.kueriTag('hai', 10, grup: true), isNull);
    });

    test('kandidatTag: tanpa diri sendiri, filter nama, maks 6', () {
      final anggota = [
        for (var i = 1; i <= 10; i++) _profil(i, nama: 'Ani $i'),
        _profil(50, nama: 'Zed'),
      ];
      final g = _percakapan(1, tipe: 'grup', anggota: anggota);
      expect(AturanChat.kandidatTag(g, 'ani', 1).length, 6);
      expect(
        AturanChat.kandidatTag(g, 'ani', 1).any((a) => a.id == 1),
        isFalse,
      );
      expect(AturanChat.kandidatTag(g, 'zed', null).single.id, 50);
      expect(AturanChat.kandidatTag(g, null, null), isEmpty);
      expect(
        AturanChat.kandidatTag(_percakapan(1, anggota: anggota), 'a', null),
        isEmpty,
      );
    });

    test('sisipTag mengganti @kueri dan menaruh kursor setelah spasi', () {
      final h = AturanChat.sisipTag('hai @an lagi', 7, 'Ani')!;
      expect(h.teks, 'hai @Ani  lagi');
      expect(h.kursor, 4 + 3 + 2);
      expect(AturanChat.sisipTag('hai', 3, 'Ani'), isNull);
    });

    test('tagTerpakai hanya yang masih tertulis', () {
      expect(AturanChat.tagTerpakai('halo @Ani', {1: 'Ani', 2: 'Budi'}), {
        1: 'Ani',
      });
    });

    test('bolehHapus: milik sendiri atau admin grup', () {
      final pribadi = _percakapan(1);
      final grupAdmin = _percakapan(1, tipe: 'grup', peranSaya: 'admin');
      expect(
        AturanChat.bolehHapus(_pesan(1, milikSaya: true), pribadi),
        isTrue,
      );
      expect(AturanChat.bolehHapus(_pesan(1), pribadi), isFalse);
      expect(AturanChat.bolehHapus(_pesan(1), grupAdmin), isTrue);
      expect(
        AturanChat.bolehHapus(_pesan(1, sistem: true), grupAdmin),
        isFalse,
      );
      expect(
        AturanChat.bolehHapus(
          _pesan(1, milikSaya: true, dihapus: true),
          pribadi,
        ),
        isFalse,
      );
      expect(
        AturanChat.bolehHapus(
          _pesan(1, milikSaya: true, dikirim: true),
          pribadi,
        ),
        isFalse,
      );
    });

    test('hariSama', () {
      expect(
        AturanChat.hariSama(DateTime(2026, 1, 2, 1), DateTime(2026, 1, 2, 23)),
        isTrue,
      );
      expect(
        AturanChat.hariSama(DateTime(2026, 1, 2), DateTime(2026, 1, 3)),
        isFalse,
      );
      expect(AturanChat.hariSama(null, DateTime(2026, 1, 3)), isFalse);
    });
  });

  group('Use case', () {
    test(
      'AksiPermintaanTeman menerima bila meminta pertemanan, selain itu kirim',
      () async {
        final repo = _RepoChat();
        final aksi = AksiPermintaanTeman(repo);
        await aksi(_profil(1, status: 'meminta_pertemanan', permintaanId: 42));
        await aksi(_profil(2, status: 'belum_berteman'));
        await aksi(_profil(3, status: 'meminta_pertemanan'));
        expect(repo.panggilan, ['terima:42', 'kirim:ME2', 'kirim:ME3']);
      },
    );

    test('SimpanGrup memilih buat grup atau tambah anggota', () async {
      final repo = _RepoChat();
      final simpan = SimpanGrup(repo);
      await simpan(nama: 'Tim', anggotaIds: [1, 2]);
      await simpan(nama: '', anggotaIds: [3], grupId: 9);
      expect(repo.panggilan, ['buatGrup:Tim:1,2', 'tambah:9:3']);
    });
  });

  group('DaftarChatController', () {
    test('muat awal mengisi daftar; versi naik memuat ulang', () async {
      final repo = _RepoChat()
        ..percakapan = [_percakapan(1)]
        ..teman = [_profil(2)];
      final c = DaftarChatController(repo: repo)..mulai();
      expect(c.memuat, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(c.memuat, isFalse);
      expect(c.percakapan.length, 1);
      expect(c.teman.length, 1);

      repo.percakapan = [_percakapan(1), _percakapan(2)];
      repo.naikkanVersi();
      await Future<void>.delayed(Duration.zero);
      expect(c.percakapan.length, 2);
      c.dispose();
    });

    test(
      'gagal memuat menyimpan galat dan mempertahankan daftar lama',
      () async {
        final repo = _RepoChat()..percakapan = [_percakapan(1)];
        final c = DaftarChatController(repo: repo)..mulai();
        await Future<void>.delayed(Duration.zero);
        repo.hasilPercakapan = const Gagal('Offline');
        await c.muatSemua();
        expect(c.galat, 'Offline');
        expect(c.percakapan.length, 1);
        repo.hasilPercakapan = null;
        await c.muatSemua();
        expect(c.galat, isNull);
        c.dispose();
      },
    );

    test('segarkan memeriksa ringkasan lalu memuat ulang', () async {
      final repo = _RepoChat();
      final c = DaftarChatController(repo: repo);
      await c.segarkan();
      expect(repo.periksa, 1);
      expect(c.memuat, isFalse);
      c.dispose();
    });

    test('dispose melepas listener versi', () async {
      final repo = _RepoChat();
      final c = DaftarChatController(repo: repo)..mulai();
      await Future<void>.delayed(Duration.zero);
      c.dispose();
      repo.naikkanVersi(); // tidak boleh melempar
      await Future<void>.delayed(Duration.zero);
    });
  });

  group('PilihTemanController', () {
    test('modeTambah menyaring yang sudah anggota dan validasi', () {
      final repo = _RepoChat();
      final c = PilihTemanController(
        repo: repo,
        teman: [_profil(1), _profil(2)],
        grupId: 9,
        sudahAnggota: {1},
      );
      expect(c.modeTambah, isTrue);
      expect(c.pilihan.map((t) => t.id), [2]);
      expect(c.validasi(''), 'Pilih minimal satu teman.');
      c.ganti(2);
      expect(c.validasi(''), isNull);
      c.ganti(2);
      expect(c.dipilih, isEmpty);
      c.dispose();
    });

    test('simpan membuat grup dengan nama terpangkas', () async {
      final repo = _RepoChat();
      final c = PilihTemanController(repo: repo, teman: [_profil(1)]);
      expect(c.validasi('  '), 'Pilih minimal satu teman.');
      c.ganti(1);
      expect(c.validasi('  '), 'Isi nama grup terlebih dahulu.');
      final hasil = await c.simpan(' Tim ');
      expect(hasil, isA<Sukses<PercakapanChat>>());
      expect(repo.panggilan, ['buatGrup:Tim:1']);
      expect(c.menyimpan, isFalse);
      c.dispose();
    });
  });

  group('TambahTemanController', () {
    test('cari sukses dan gagal', () async {
      final repo = _RepoChat();
      final c = TambahTemanController(repo: repo);
      await c.cari('ME7');
      expect(c.hasil?.id, 7);
      expect(c.galat, isNull);
      expect(c.tombol.label, 'TAMBAH TEMAN');

      repo.hasilCari = const Gagal('Tidak ditemukan');
      await c.cari('XX');
      expect(c.hasil, isNull);
      expect(c.galat, 'Tidak ditemukan');
      expect(await c.aksi(), isNull);
      c.dispose();
    });

    test('aksi menerima permintaan masuk', () async {
      final repo = _RepoChat()
        ..hasilCari = Sukses(
          _profil(7, status: 'meminta_pertemanan', permintaanId: 5),
        );
      final c = TambahTemanController(repo: repo);
      await c.cari('ME7');
      expect(c.tombol.label, 'TERIMA PERMINTAAN');
      final r = await c.aksi();
      expect(r, isA<Sukses<String>>());
      expect(repo.panggilan, ['terima:5']);
      expect(c.mengirim, isFalse);
      c.periksaRingkasan();
      expect(repo.periksa, 1);
      c.dispose();
    });
  });

  group('RuangChatController', () {
    RuangChatController buat(
      _RepoChat repo, {
      PercakapanChat? p,
      _Pemilih? pem,
    }) => RuangChatController(
      percakapan: p ?? _percakapan(1),
      repo: repo,
      pemilih: pem ?? _Pemilih(),
      intervalPolling: null,
    );

    test(
      'mulai menandai percakapan aktif; dispose menghapus & memeriksa',
      () async {
        final repo = _RepoChat()..hasilPesan = Sukses([_pesan(1), _pesan(2)]);
        final c = buat(repo)..mulai();
        expect(repo.percakapanAktifId, 1);
        await Future<void>.delayed(Duration.zero);
        expect(c.memuat, isFalse);
        expect(c.pesan.length, 2);
        expect(c.sayaId, 99);
        c.dispose();
        expect(repo.percakapanAktifId, isNull);
        expect(repo.periksa, 1);
      },
    );

    test('muatBaru memakai setelahId dan menambah hanya pesan baru', () async {
      final repo = _RepoChat()..hasilPesan = Sukses([_pesan(1), _pesan(2)]);
      final c = buat(repo)..mulai();
      await Future<void>.delayed(Duration.zero);
      repo.hasilPesan = Sukses([_pesan(2), _pesan(3)]);
      await c.muatBaru();
      expect(c.pesan.map((p) => p.id), [1, 2, 3]);
      expect(repo.panggilan.last, 'pesan:2:');
      c.dispose();
    });

    test('muatLama menyisipkan di awal lalu berhenti bila habis', () async {
      final repo = _RepoChat()
        ..hasilPesan = Sukses([for (var i = 51; i <= 100; i++) _pesan(i)]);
      final c = buat(repo)..mulai();
      await Future<void>.delayed(Duration.zero);
      repo.hasilPesan = Sukses([for (var i = 1; i <= 50; i++) _pesan(i)]);
      await c.muatLama();
      expect(c.pesan.first.id, 1);
      expect(c.pesan.length, 100);
      repo.hasilPesan = Sukses([_pesan(0)]);
      await c.muatLama();
      expect(c.pesan.length, 101);
      final n = repo.panggilan.length;
      await c.muatLama(); // habis (kurang dari 50)
      expect(repo.panggilan.length, n);
      c.dispose();
    });

    test(
      'kirimTeks sukses mengganti pesan sementara dengan pesan server',
      () async {
        final repo = _RepoChat();
        final c = buat(repo)..mulai();
        await Future<void>.delayed(Duration.zero);
        final ok = await c.kirimTeks('halo');
        expect(ok, isTrue);
        expect(repo.teksTerakhir, 'halo');
        expect(c.pesan.map((p) => p.id), [500]);
        expect(c.pesan.any((p) => p.sedangDikirim), isFalse);
        expect(c.mengirim, isFalse);
        c.dispose();
      },
    );

    test(
      'kirimTeks gagal memulihkan balasan, memanggil galat, mengembalikan false',
      () async {
        final repo = _RepoChat()..hasilKirim = const Gagal('Gagal kirim');
        final c = buat(repo)..mulai();
        await Future<void>.delayed(Duration.zero);
        String? galat;
        c.onGalat = (p) => galat = p;
        final dibalas = _pesan(7);
        expect(c.balasPesan(dibalas), isTrue);
        final ok = await c.kirimTeks('halo');
        expect(ok, isFalse);
        expect(galat, 'Gagal kirim');
        expect(c.balas?.id, 7);
        expect(c.pesan, isEmpty);
        expect(repo.balasTerakhir, 7);
        c.dispose();
      },
    );

    test('balasPesan menolak pesan sistem/terhapus/sementara', () {
      final c = buat(_RepoChat());
      expect(c.balasPesan(_pesan(1, sistem: true)), isFalse);
      expect(c.balasPesan(_pesan(1, dihapus: true)), isFalse);
      expect(c.balasPesan(_pesan(1, dikirim: true)), isFalse);
      expect(c.balas, isNull);
      c.dispose();
    });

    test('tag grup: kueri, pilihTag, dan dikirim sebagai tag_ids', () async {
      final repo = _RepoChat();
      final grup = _percakapan(
        1,
        tipe: 'grup',
        anggota: [
          _profil(99, nama: 'Saya'),
          _profil(2, nama: 'Ani'),
        ],
      );
      repo.hasilDetail = Sukses(grup);
      final c = buat(repo, p: grup)..mulai();
      await Future<void>.delayed(Duration.zero);
      c.saatInputBerubah('hi @an', 6);
      expect(c.kueriTag, 'an');
      expect(c.kandidatTag.map((a) => a.id), [2]);
      final h = c.pilihTag(c.kandidatTag.single, 'hi @an', 6)!;
      expect(h.teks, 'hi @Ani ');
      await c.kirimTeks('hi @Ani');
      expect(repo.tagTerakhir, [2]);
      expect(repo.mengetik, [
        1,
      ]); // mengetik terkirim satu kali (throttle 3 dtk)
      c.dispose();
    });

    test('hapusPesan menandai terhapus; gagal memulihkan', () async {
      final repo = _RepoChat()
        ..hasilPesan = Sukses([_pesan(1, milikSaya: true)]);
      final c = buat(repo)..mulai();
      await Future<void>.delayed(Duration.zero);
      String? galat;
      c.onGalat = (p) => galat = p;
      await c.hapusPesan(c.pesan.first);
      expect(c.pesan.first.dihapus, isTrue);

      repo.hasilPesan = Sukses([_pesan(2, milikSaya: true)]);
      final c2 = buat(repo..hasilHapus = const Gagal('Tak bisa'))..mulai();
      await Future<void>.delayed(Duration.zero);
      c2.onGalat = (p) => galat = p;
      await c2.hapusPesan(c2.pesan.first);
      expect(c2.pesan.first.dihapus, isFalse);
      expect(galat, 'Tak bisa');
      c.dispose();
      c2.dispose();
    });

    test('muatStatus memperbarui status & menandai pesan terhapus', () async {
      final repo = _RepoChat()..hasilPesan = Sukses([_pesan(1), _pesan(2)]);
      final c = buat(repo)..mulai();
      await Future<void>.delayed(Duration.zero);
      repo.hasilStatus = const Sukses(
        StatusChat(diterimaSemuaId: 2, dibacaSemuaId: 1, dihapusIds: {2}),
      );
      await c.muatStatus();
      expect(c.statusKirim(c.pesan[0]), 3);
      expect(c.pesan[1].dihapus, isTrue);
      c.dispose();
    });

    test(
      'kirimFoto & kirimDokumen lewat pemilih; dokumen gagal -> galat',
      () async {
        final repo = _RepoChat();
        final pem = _Pemilih()
          ..foto = BerkasChat(nama: 'a.jpg', bytes: Uint8List.fromList([1, 2]))
          ..dokumen = const Gagal('File tidak dapat dibaca.');
        final c = buat(repo, pem: pem)..mulai();
        await Future<void>.delayed(Duration.zero);
        String? galat;
        c.onGalat = (p) => galat = p;
        await c.kirimFoto(SumberFoto.galeri);
        expect(repo.panggilan.last, 'lampiran:gambar:a.jpg');
        await c.kirimDokumen();
        expect(galat, 'File tidak dapat dibaca.');
        pem.dokumen = Sukses(
          BerkasChat(nama: 'b.pdf', bytes: Uint8List.fromList([1])),
        );
        await c.kirimDokumen();
        expect(repo.panggilan.last, 'lampiran:dokumen:b.pdf');
        c.dispose();
      },
    );

    test('timer polling berhenti setelah dispose', () async {
      final repo = _RepoChat();
      final c = RuangChatController(
        percakapan: _percakapan(1),
        repo: repo,
        pemilih: _Pemilih(),
        intervalPolling: const Duration(milliseconds: 10),
      )..mulai();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      c.dispose();
      final n = repo.panggilan.length;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(repo.panggilan.length, n);
    });
  });

  group('InfoGrupController', () {
    InfoGrupController buat(_RepoChat repo, [_Pemilih? pem]) =>
        InfoGrupController(
          grup: _percakapan(5, tipe: 'grup', nama: 'Lama', peranSaya: 'admin'),
          repo: repo,
          pemilih: pem ?? _Pemilih(),
        );

    test('mulai memuat detail dan sayaId', () async {
      final c = buat(_RepoChat())..mulai();
      await Future<void>.delayed(Duration.zero);
      expect(c.grup.nama, 'Detail');
      expect(c.sayaId, 99);
      c.dispose();
    });

    test('simpanProfil mengembalikan pesan sesuai hasil', () async {
      final repo = _RepoChat();
      final c = buat(repo);
      expect(await c.simpanProfil(nama: 'Baru'), 'Profil grup diperbarui.');
      expect(repo.namaProfilGrup, 'Baru');
      expect(c.menyimpan, isFalse);

      repo.hasilProfilGrup = const Gagal('Ditolak');
      expect(await c.simpanProfil(nama: 'X'), 'Ditolak');

      repo.hasilProfilGrup = Sukses(
        _percakapan(5, tipe: 'grup', nama: 'Hasil'),
      );
      await c.simpanProfil(nama: 'Y');
      expect(c.grup.nama, 'Hasil');
      c.dispose();
    });

    test(
      'pilihGambar dibatalkan tidak menyimpan; terpilih menyimpan foto',
      () async {
        final repo = _RepoChat();
        final pem = _Pemilih();
        final c = buat(repo, pem);
        expect(await c.pilihGambar(latar: false), isNull);
        pem.gambarGrup = BerkasChat(
          nama: 'g.jpg',
          bytes: Uint8List.fromList([9]),
        );
        expect(await c.pilihGambar(latar: false), 'Profil grup diperbarui.');
        expect(repo.fotoProfilGrup, [9]);
        c.dispose();
      },
    );

    test('jadikanAdmin dan muatTeman', () async {
      final repo = _RepoChat()..teman = [_profil(3)];
      final c = buat(repo);
      expect(
        await c.jadikanAdmin(_profil(3, nama: 'Cici')),
        'Cici kini admin.',
      );
      repo.hasilAdmin = const Gagal('Bukan admin');
      expect(await c.jadikanAdmin(_profil(3)), 'Bukan admin');
      expect((await c.muatTeman()).length, 1);
      expect(await c.keluar(), isA<Sukses<void>>());
      c.dispose();
    });
  });
}
