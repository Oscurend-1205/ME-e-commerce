import 'dart:async';

import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/lookbook/domain/aturan_lookbook.dart';
import 'package:fashion_store/fitur/lookbook/domain/lookbook_repository.dart';
import 'package:fashion_store/fitur/lookbook/domain/usecases/muat_lookbook.dart';
import 'package:fashion_store/fitur/lookbook/presentation/lookbook_controller.dart';
import 'package:fashion_store/models/lookbook.dart';
import 'package:flutter_test/flutter_test.dart';

LookbookItem _l(int id, int urutan) => LookbookItem(
  id: id,
  edisi: 'E',
  judul: 'J$id',
  subjudul: '',
  kutipan: '',
  cerita: '',
  gambarUtamaUrl: '',
  galeriUrls: const [],
  urutan: urutan,
);

class _Repo implements LookbookRepository {
  Hasil<List<LookbookItem>> hasil = const Sukses(<LookbookItem>[]);
  Completer<Hasil<List<LookbookItem>>>? tahan;
  int dipanggil = 0;

  @override
  Future<Hasil<List<LookbookItem>>> ambil() {
    dipanggil++;
    return tahan?.future ?? Future.value(hasil);
  }
}

void main() {
  group('AturanLookbook', () {
    test('urutkan menurut urutan menaik tanpa mengubah asal', () {
      final asal = [_l(1, 3), _l(2, 1), _l(3, 2)];
      expect(AturanLookbook.urutkan(asal).map((e) => e.id), [2, 3, 1]);
      expect(asal.first.id, 1);
    });

    test('paragraf memangkas dan membuang baris kosong', () {
      expect(AturanLookbook.paragraf(' a \n\n  b\n   \n'), ['a', 'b']);
      expect(AturanLookbook.paragraf(''), isEmpty);
    });

    test('labelNomor', () {
      expect(AturanLookbook.labelNomor(1, 5), 'ME LOOKBOOK — 01/05');
      expect(AturanLookbook.labelNomor(12, 12), 'ME LOOKBOOK — 12/12');
    });
  });

  test('MuatLookbook mengurutkan dan meneruskan galat', () async {
    final r = _Repo()..hasil = Sukses([_l(1, 2), _l(2, 1)]);
    final h = await MuatLookbook(r)();
    expect((h as Sukses<List<LookbookItem>>).data.first.id, 2);
    r.hasil = const Gagal('putus');
    final g = await MuatLookbook(r)();
    expect((g as Gagal).pesan, 'putus');
  });

  group('LookbookController', () {
    test('memuat -> berhasil', () async {
      final r = _Repo()..hasil = Sukses([_l(1, 2), _l(2, 1)]);
      final c = LookbookController(r);
      expect(c.memuat, isTrue);
      await c.muat();
      expect(c.memuat, isFalse);
      expect(c.galat, isNull);
      expect(c.edisi.map((e) => e.id), [2, 1]);
      c.dispose();
    });

    test('galat menyimpan pesan, edisi lama tidak hilang', () async {
      final r = _Repo()..hasil = Sukses([_l(1, 1)]);
      final c = LookbookController(r);
      await c.muat();
      r.hasil = const Gagal('offline');
      await c.muat();
      expect(c.galat, 'offline');
      expect(c.edisi, hasLength(1));
      r.hasil = Sukses([_l(1, 1)]);
      await c.muat();
      expect(c.galat, isNull);
      c.dispose();
    });

    test('muat ulang menyalakan memuat lagi (perilaku asli)', () async {
      final r = _Repo()..tahan = Completer();
      final c = LookbookController(r);
      final f = c.muat();
      expect(c.memuat, isTrue);
      r.tahan!.complete(const Sukses(<LookbookItem>[]));
      await f;
      expect(c.memuat, isFalse);
      c.dispose();
    });

    test('hasil setelah dispose diabaikan', () async {
      final r = _Repo()..tahan = Completer();
      final c = LookbookController(r);
      final f = c.muat();
      c.dispose();
      r.tahan!.complete(Sukses([_l(1, 1)]));
      await f;
      expect(c.edisi, isEmpty);
    });

    test('mulai memuat dan animasi masuk berakhir', () async {
      final r = _Repo();
      final c = LookbookController(r)..mulai();
      expect(r.dipanggil, 1);
      expect(c.animasiMasuk, isTrue);
      await Future.delayed(const Duration(seconds: 2));
      expect(c.animasiMasuk, isFalse);
      c.dispose();
    });
  });
}
