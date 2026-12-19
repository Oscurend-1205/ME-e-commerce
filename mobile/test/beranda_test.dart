import 'dart:async';

import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/beranda/domain/aturan_beranda.dart';
import 'package:fashion_store/fitur/beranda/domain/beranda_repository.dart';
import 'package:fashion_store/fitur/beranda/domain/usecases/muat_produk_baru.dart';
import 'package:fashion_store/fitur/beranda/domain/usecases/toggle_favorit.dart';
import 'package:fashion_store/fitur/beranda/presentation/beranda_controller.dart';
import 'package:fashion_store/fitur/beranda/presentation/me_prive_controller.dart';
import 'package:fashion_store/models/hero_banner.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Produk _p(int id) => Produk.fromJson({
  'id': id,
  'nama': 'Produk $id',
  'harga': 100000,
  'kategori': 'Baju',
  'tersedia': true,
});

HeroBannerModel _b(int id) => HeroBannerModel(
  id: id,
  judul: 'B$id',
  subjudul: '',
  koleksi: '',
  gambar: '',
  gambarUrl: '',
  urutan: id,
);

class _Repo implements BerandaRepository {
  final ValueNotifier<int> versi = ValueNotifier(0);
  final ValueNotifier<Set<int>> _fav = ValueNotifier({});
  List<HeroBannerModel> cacheBanner = const [];
  List<HeroBannerModel>? hasilBanner;
  List<Produk>? cacheProduk;
  Hasil<List<Produk>> hasilProduk = const Sukses(<Produk>[]);
  Completer<Hasil<List<Produk>>>? tahan;
  int sinkron = 0;
  int muatProdukDipanggil = 0;
  String? hasilTentangKami;

  @override
  Listenable get versiKatalog => versi;
  @override
  List<HeroBannerModel> get bannerTersimpan => cacheBanner;
  @override
  Future<List<HeroBannerModel>?> muatBanner() async => hasilBanner;
  @override
  List<Produk>? get produkTersimpan => cacheProduk;
  @override
  Future<Hasil<List<Produk>>> muatProduk({bool paksa = false}) {
    muatProdukDipanggil++;
    return tahan?.future ?? Future.value(hasilProduk);
  }

  @override
  ValueListenable<Set<int>> get favorit => _fav;
  @override
  bool apakahFavorit(int id) => _fav.value.contains(id);
  @override
  void toggleFavorit(int id) {
    final s = Set<int>.of(_fav.value);
    s.contains(id) ? s.remove(id) : s.add(id);
    _fav.value = s;
  }

  @override
  Future<Hasil<void>> tambahKeTas({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async => const Sukses<void>(null);

  @override
  Future<void> sinkronkanKeranjang() async => sinkron++;

  @override
  Future<String?> muatTentangKami() async => hasilTentangKami;
}

BerandaController _ctrl(_Repo r, {bool ambient = false}) =>
    BerandaController(repositori: r, ambientAktif: () => ambient);

void main() {
  group('AturanBeranda', () {
    test('urutkanTerbaru: id terbesar dulu, maksimal 6', () {
      final hasil = AturanBeranda.urutkanTerbaru(
        List.generate(9, (i) => _p(i + 1)),
      );
      expect(hasil.map((e) => e.id), [9, 8, 7, 6, 5, 4]);
    });

    test('emailValid', () {
      expect(AturanBeranda.emailValid(' a@b.co '), isTrue);
      expect(AturanBeranda.emailValid('a@b'), isFalse);
      expect(AturanBeranda.emailValid('a b@c.de'), isFalse);
      expect(AturanBeranda.emailValid(''), isFalse);
    });

    test('bannerBawaan berisi satu slide ME Minimalism', () {
      expect(AturanBeranda.bannerBawaan, hasLength(1));
      expect(AturanBeranda.bannerBawaan.first.judul, 'ME Minimalism');
    });
  });

  group('use case', () {
    test('MuatProdukBaru.tersimpan null bila cache kosong/tidak ada', () {
      final r = _Repo();
      expect(MuatProdukBaru(r).tersimpan(), isNull);
      r.cacheProduk = [];
      expect(MuatProdukBaru(r).tersimpan(), isNull);
      r.cacheProduk = [_p(1), _p(2)];
      expect(MuatProdukBaru(r).tersimpan()!.first.id, 2);
    });

    test('MuatProdukBaru meneruskan galat', () async {
      final r = _Repo()..hasilProduk = const Gagal('x', kode: 'TIMEOUT');
      final h = await MuatProdukBaru(r)();
      expect(h, isA<Gagal<List<Produk>>>());
      expect((h as Gagal).kode, 'TIMEOUT');
    });

    test('ToggleFavorit mengembalikan status baru', () {
      final r = _Repo();
      final t = ToggleFavorit(r);
      expect(t(5), isTrue);
      expect(t(5), isFalse);
    });
  });

  group('BerandaController', () {
    test('memuat produk dan banner dari server', () async {
      final r = _Repo()
        ..hasilBanner = [_b(1), _b(2)]
        ..hasilProduk = Sukses([_p(1), _p(3), _p(2)]);
      final c = _ctrl(r);
      await c.muatSemua();
      expect(c.banner.map((e) => e.id), [1, 2]);
      expect(c.baruTiba.map((e) => e.id), [3, 2, 1]);
      expect(c.statusBaru, StatusBaruTiba.berhasil);
      expect(r.sinkron, 1);
      c.dispose();
    });

    test('banner kosong memakai banner bawaan', () async {
      final r = _Repo()..hasilBanner = null;
      final c = _ctrl(r);
      await c.muatSemua();
      expect(c.banner.single.judul, 'ME Minimalism');
      c.dispose();
    });

    test('banner dari cache dipakai bila server gagal', () async {
      final r = _Repo()
        ..cacheBanner = [_b(7)]
        ..hasilBanner = null;
      final c = _ctrl(r);
      await c.muatSemua();
      expect(c.banner.single.id, 7);
      c.dispose();
    });

    test('produk kosong -> status kosong; galat -> galat', () async {
      final r = _Repo()..hasilProduk = const Sukses(<Produk>[]);
      final c = _ctrl(r);
      await c.muatBaruTiba();
      expect(c.statusBaru, StatusBaruTiba.kosong);
      r.hasilProduk = const Gagal('x');
      await c.muatBaruTiba();
      // daftar kosong -> galat
      expect(c.statusBaru, StatusBaruTiba.galat);
      c.dispose();
    });

    test('galat tidak menimpa daftar yang sudah ada', () async {
      final r = _Repo()..hasilProduk = Sukses([_p(1)]);
      final c = _ctrl(r);
      await c.muatBaruTiba();
      r.hasilProduk = const Gagal('x');
      await c.muatBaruTiba();
      expect(c.baruTiba, hasLength(1));
      expect(c.statusBaru, StatusBaruTiba.berhasil);
      c.dispose();
    });

    test('cache tampil dulu sebelum server menjawab', () async {
      final r = _Repo()
        ..cacheProduk = [_p(1), _p(2)]
        ..tahan = Completer();
      final c = _ctrl(r);
      final f = c.muatBaruTiba();
      expect(c.statusBaru, StatusBaruTiba.berhasil);
      expect(c.baruTiba.first.id, 2);
      r.tahan!.complete(Sukses([_p(9)]));
      await f;
      expect(c.baruTiba.single.id, 9);
      c.dispose();
    });

    test('skeleton dipaksa hilang setelah 3 detik', () async {
      final r = _Repo()..tahan = Completer();
      final c = _ctrl(r);
      unawaited(c.muatBaruTiba());
      expect(c.statusBaru, StatusBaruTiba.memuat);
      await Future.delayed(
        BerandaController.batasBuffer + const Duration(milliseconds: 100),
      );
      expect(c.statusBaru, StatusBaruTiba.kosong);
      r.tahan!.complete(const Sukses(<Produk>[]));
      c.dispose();
    });

    test(
      'sinyal versi katalog memicu muat ulang; berhenti setelah dispose',
      () async {
        final r = _Repo()..hasilProduk = Sukses([_p(1)]);
        final c = _ctrl(r)..mulai();
        r.versi.value++;
        await Future.delayed(Duration.zero);
        expect(r.muatProdukDipanggil, 1);
        c.dispose();
        r.versi.value++;
        expect(r.muatProdukDipanggil, 1);
      },
    );

    test('hasil yang tiba setelah dispose diabaikan tanpa galat', () async {
      final r = _Repo()..tahan = Completer();
      final c = _ctrl(r);
      final f = c.muatBaruTiba();
      c.dispose();
      r.tahan!.complete(Sukses([_p(1)]));
      await f;
      expect(c.baruTiba, isEmpty);
    });

    test('toggleFavorit & sinkron keranjang', () async {
      final r = _Repo();
      final c = _ctrl(r);
      expect(c.toggleFavorit(1), isTrue);
      expect(c.favorit.value, {1});
      await c.sinkronkanKeranjang();
      expect(r.sinkron, 1);
      c.dispose();
    });
  });

  group('MePriveController', () {
    test('email tidak valid memanggil callback galat saja', () async {
      final c = MePriveController();
      var galat = 0;
      await c.daftar(
        'salah',
        jedaCelebrate: Duration.zero,
        emailTidakValid: () => galat++,
      );
      expect(galat, 1);
      expect(c.memuat, isFalse);
      expect(c.berhasil, isFalse);
      c.dispose();
    });

    test('alur memuat -> berhasil -> kembali normal', () async {
      final c = MePriveController();
      final status = <String>[];
      c.addListener(() => status.add('${c.memuat}/${c.berhasil}'));
      var ok = 0;
      await c.daftar(
        'a@b.co',
        jedaCelebrate: Duration.zero,
        setelahBerhasil: () => ok++,
      );
      expect(status, ['true/false', 'false/true', 'false/false']);
      expect(ok, 1);
      c.dispose();
    });

    test('dispose di tengah proses tidak melempar', () async {
      final c = MePriveController();
      final f = c.daftar(
        'a@b.co',
        jedaCelebrate: const Duration(milliseconds: 10),
      );
      c.dispose();
      await f;
    });

    test('muatSemua memperbarui tentangKamiMd dari repositori', () async {
      final r = _Repo()..hasilTentangKami = '# Tentang Studio';
      final c = _ctrl(r);
      await c.muatSemua();
      await Future<void>.delayed(Duration.zero);
      expect(c.tentangKamiMd, '# Tentang Studio');
      c.dispose();
    });
  });
}
