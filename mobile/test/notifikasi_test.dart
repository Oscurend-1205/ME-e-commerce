import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/notifikasi/domain/aturan_notifikasi.dart';
import 'package:fashion_store/fitur/notifikasi/domain/notifikasi_repository.dart';
import 'package:fashion_store/fitur/notifikasi/domain/usecases/muat_permintaan_teman.dart';
import 'package:fashion_store/fitur/notifikasi/domain/usecases/terima_permintaan_teman.dart';
import 'package:fashion_store/fitur/notifikasi/domain/usecases/tolak_permintaan_teman.dart';
import 'package:fashion_store/fitur/notifikasi/presentation/notifikasi_controller.dart';
import 'package:fashion_store/models/chat.dart';
import 'package:fashion_store/services/state_notifikasi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

PermintaanTeman _teman(int id) => PermintaanTeman(
  id: id,
  pelanggan: ProfilChat(id: id + 100, kodeProfil: 'K$id', nama: 'Teman $id'),
);

class _Repo implements NotifikasiRepository {
  Hasil<List<PermintaanTeman>> hasil = Sukses([_teman(1), _teman(2)]);
  Hasil<String> hasilAksi = const Sukses('Diterima.');
  int muat = 0;
  final aksi = <String>[];

  @override
  Future<Hasil<List<PermintaanTeman>>> permintaanMasuk() async {
    muat++;
    return hasil;
  }

  @override
  Future<Hasil<String>> terima(int id) async {
    aksi.add('terima:$id');
    return hasilAksi;
  }

  @override
  Future<Hasil<String>> tolak(int id) async {
    aksi.add('tolak:$id');
    return hasilAksi;
  }
}

class _Ctx {
  final _Repo repo;
  final daftar = ValueNotifier<List<ItemNotifikasi>>([]);
  final belumDibaca = ValueNotifier<int>(0);
  final permintaan = ValueNotifier<int>(0);
  int periksaChat = 0;
  final dibaca = <String>[];
  int semuaDibaca = 0;
  late final NotifikasiController c;

  _Ctx(this.repo) {
    c = NotifikasiController(
      muatPermintaan: MuatPermintaanTeman(repo),
      terima: TerimaPermintaanTeman(repo),
      tolak: TolakPermintaanTeman(repo),
      daftarNotifikasi: daftar,
      jumlahBelumDibaca: belumDibaca,
      permintaanMasukBerubah: permintaan,
      periksaChat: () async => periksaChat++,
      tandaiDibaca: (id) async => dibaca.add(id),
      tandaiSemuaDibaca: () async => semuaDibaca++,
    );
  }
}

void main() {
  group('AturanNotifikasi.formatWaktu', () {
    final sekarang = DateTime(2026, 3, 12, 15, 0);

    test('hari ini = jam:menit', () {
      expect(
        AturanNotifikasi.formatWaktu(DateTime(2026, 3, 12, 9, 5), sekarang),
        '09:05',
      );
    });

    test('kemarin', () {
      expect(
        AturanNotifikasi.formatWaktu(DateTime(2026, 3, 11, 23, 59), sekarang),
        'Kemarin',
      );
    });

    test('lebih lama = dd/mm', () {
      expect(
        AturanNotifikasi.formatWaktu(DateTime(2026, 3, 1, 8), sekarang),
        '01/03',
      );
    });

    test('bisaDibuka hanya bila ada nomor pesanan', () {
      expect(AturanNotifikasi.bisaDibuka(null), isFalse);
      expect(AturanNotifikasi.bisaDibuka('ME-1'), isTrue);
    });
  });

  group('NotifikasiController', () {
    test('mulai memuat permintaan masuk', () async {
      final x = _Ctx(_Repo());
      expect(x.c.memuat, isTrue);
      await x.c.mulai();
      expect(x.c.memuat, isFalse);
      expect(x.c.masuk.map((e) => e.id), [1, 2]);
      x.c.dispose();
    });

    test('gagal memuat: memuat selesai, daftar lama dipertahankan', () async {
      final repo = _Repo();
      final x = _Ctx(repo);
      await x.c.mulai();
      repo.hasil = const Gagal('offline');
      await x.c.muatPermintaan();
      expect(x.c.memuat, isFalse);
      expect(x.c.masuk.length, 2);
      x.c.dispose();
    });

    test('terima: pesan server ditampilkan lalu daftar disegarkan', () async {
      final repo = _Repo();
      final x = _Ctx(repo);
      await x.c.mulai();
      repo.hasil = Sukses([_teman(2)]);

      final pesan = <String>[];
      await x.c.prosesPermintaan(
        x.c.masuk.first,
        terima: true,
        saatPesan: pesan.add,
      );
      expect(repo.aksi, ['terima:1']);
      expect(pesan, ['Diterima.']);
      expect(x.periksaChat, 1);
      expect(repo.muat, 2);
      expect(x.c.masuk.map((e) => e.id), [2]);
      x.c.dispose();
    });

    test('tolak gagal: pesan galat server tetap ditampilkan', () async {
      final repo = _Repo()..hasilAksi = const Gagal('Gagal menolak.');
      final x = _Ctx(repo);
      await x.c.mulai();
      final pesan = <String>[];
      await x.c.prosesPermintaan(
        x.c.masuk.first,
        terima: false,
        saatPesan: pesan.add,
      );
      expect(repo.aksi, ['tolak:1']);
      expect(pesan, ['Gagal menolak.']);
      x.c.dispose();
    });

    test('tandai dibaca meneruskan ke state notifikasi', () async {
      final x = _Ctx(_Repo());
      x.c.tandaiDibaca('a');
      x.c.tandaiSemuaDibaca();
      expect(x.dibaca, ['a']);
      expect(x.semuaDibaca, 1);
      x.c.dispose();
    });

    test(
      'hasil setelah dispose tidak memberi tahu / menampilkan pesan',
      () async {
        final x = _Ctx(_Repo());
        var n = 0;
        x.c.addListener(() => n++);
        final f = x.c.mulai();
        x.c.dispose();
        await f;
        expect(n, 0);

        final y = _Ctx(_Repo());
        final pesan = <String>[];
        final g = y.c.prosesPermintaan(
          _teman(1),
          terima: true,
          saatPesan: pesan.add,
        );
        y.c.dispose();
        await g;
        expect(pesan, isEmpty);
      },
    );
  });
}
