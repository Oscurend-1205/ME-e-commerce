import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/akun/domain/akun_repository.dart';
import 'package:fashion_store/fitur/akun/domain/aturan_profil.dart';
import 'package:fashion_store/fitur/akun/domain/penyedia_foto.dart';
import 'package:fashion_store/fitur/akun/domain/usecases/hapus_akun.dart';
import 'package:fashion_store/fitur/akun/domain/usecases/keluar_akun.dart';
import 'package:fashion_store/fitur/akun/domain/usecases/ubah_foto_profil.dart';
import 'package:fashion_store/fitur/akun/presentation/akun_controller.dart';
import 'package:fashion_store/fitur/akun/presentation/dialog_hapus_akun.dart';
import 'package:fashion_store/fitur/akun/presentation/hapus_akun_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements AkunRepository {
  Hasil<void> hasilLogout = const Sukses<void>(null);
  Hasil<void> hasilHapus = const Sukses<void>(null);
  Hasil<String?> hasilFoto = const Sukses('https://x/foto.jpg');
  final log = <String>[];

  @override
  Future<Hasil<void>> logout() async {
    log.add('logout');
    return hasilLogout;
  }

  @override
  Future<Hasil<void>> hapusAkun(String password) async {
    log.add('hapus:$password');
    return hasilHapus;
  }

  @override
  Future<Hasil<String?>> unggahFotoProfil(String pathFile) async {
    log.add('unggah:$pathFile');
    return hasilFoto;
  }
}

class _Foto implements PenyediaFoto {
  StatusIzinFoto izin = StatusIzinFoto.diberikan;
  String? path = '/tmp/a.jpg';
  int pengaturan = 0;
  SumberFoto? sumberTerakhir;

  @override
  Future<StatusIzinFoto> pastikanIzin(SumberFoto sumber) async {
    sumberTerakhir = sumber;
    return izin;
  }

  @override
  Future<String?> pilihFoto(SumberFoto sumber) async => path;

  @override
  Future<void> bukaPengaturan() async => pengaturan++;
}

class _Ctx {
  final repo = _Repo();
  final foto = _Foto();
  final log = <String>[];
  late final AkunController c = AkunController(
    keluar: KeluarAkun(repo),
    ubahFoto: UbahFotoProfil(repo, foto),
    bukaPengaturan: foto.bukaPengaturan,
    akhiriSesiLokal: () => log.add('sesi_berakhir'),
    sinkronkanKeranjang: () async => log.add('sinkron'),
    setFoto: (u) => log.add('foto:$u'),
    setNama: (n) => log.add('nama:$n'),
    setEmail: (e) => log.add('email:$e'),
  );
}

void main() {
  group('AturanProfil', () {
    test('normalisasi: trim dan abaikan kolom kosong', () {
      final p = AturanProfil.normalisasi('  Ani ', '   ');
      expect(p.nama, 'Ani');
      expect(p.email, isNull);
      expect(p.kosong, isFalse);
      expect(AturanProfil.normalisasi(' ', '').kosong, isTrue);
      expect(AturanProfil.normalisasi('', ' a@b.c ').email, 'a@b.c');
    });

    test('inisial: huruf pertama kapital, M bila kosong', () {
      expect(AturanProfil.inisial('budi'), 'B');
      expect(AturanProfil.inisial(''), 'M');
    });

    test('passwordTerisi tidak men-trim', () {
      expect(AturanProfil.passwordTerisi(''), isFalse);
      expect(AturanProfil.passwordTerisi(' '), isTrue);
    });
  });

  group('UbahFotoProfil', () {
    test(
      'izin ditolak (biasa/permanen) tidak memilih atau mengunggah',
      () async {
        final repo = _Repo();
        final foto = _Foto()..izin = StatusIzinFoto.ditolakPermanen;
        final h = await UbahFotoProfil(repo, foto)(SumberFoto.galeri);
        expect(h, isA<IzinFotoDitolak>());
        expect((h as IzinFotoDitolak).permanen, isTrue);
        expect(h.sumber, SumberFoto.galeri);
        expect(repo.log, isEmpty);

        foto.izin = StatusIzinFoto.ditolak;
        final h2 = await UbahFotoProfil(repo, foto)(SumberFoto.kamera);
        expect((h2 as IzinFotoDitolak).permanen, isFalse);
      },
    );

    test('pemilih dibatalkan atau tidak aktif lagi: tanpa unggah', () async {
      final repo = _Repo();
      final foto = _Foto()..path = null;
      expect(
        await UbahFotoProfil(repo, foto)(SumberFoto.kamera),
        isA<PemilihanFotoBatal>(),
      );
      foto.path = '/a.jpg';
      expect(
        await UbahFotoProfil(repo, foto)(
          SumberFoto.kamera,
          masihAktif: () => false,
        ),
        isA<PemilihanFotoBatal>(),
      );
      expect(repo.log, isEmpty);
    });

    test('sukses memanggil saatMengunggah sebelum unggah', () async {
      final repo = _Repo();
      var sebelum = -1;
      final h = await UbahFotoProfil(repo, _Foto())(
        SumberFoto.galeri,
        saatMengunggah: () => sebelum = repo.log.length,
      );
      expect(sebelum, 0);
      expect((h as FotoProfilTerunggah).url, 'https://x/foto.jpg');
      expect(repo.log, ['unggah:/tmp/a.jpg']);
    });

    test('gagal membawa pesan server', () async {
      final repo = _Repo()..hasilFoto = const Gagal('Terlalu besar');
      final h = await UbahFotoProfil(repo, _Foto())(SumberFoto.galeri);
      expect((h as UnggahFotoGagal).pesan, 'Terlalu besar');
    });
  });

  group('AkunController', () {
    test(
      'keluar sukses: sesi lokal diakhiri, pesan "Anda telah keluar."',
      () async {
        final x = _Ctx();
        expect(await x.c.keluar(), 'Anda telah keluar.');
        expect(x.log, ['sesi_berakhir']);
        x.c.dispose();
      },
    );

    test('keluar gagal di server: sesi lokal tetap diakhiri', () async {
      final x = _Ctx();
      x.repo.hasilLogout = const Gagal('offline');
      expect(await x.c.keluar(), 'Sesi lokal diakhiri.');
      expect(x.log, ['sesi_berakhir']);
      x.c.dispose();
    });

    test('keluar setelah dispose: sesi diakhiri tanpa pesan', () async {
      final x = _Ctx();
      final f = x.c.keluar();
      x.c.dispose();
      expect(await f, isNull);
      expect(x.log, ['sesi_berakhir']);
    });

    test(
      'setelahMasuk menyinkronkan keranjang; setelahAkunDihapus keluar',
      () async {
        final x = _Ctx();
        await x.c.setelahMasuk();
        x.c.setelahAkunDihapus();
        expect(x.log, ['sinkron', 'sesi_berakhir']);
        x.c.dispose();
      },
    );

    test('simpanProfil menerapkan hanya kolom terisi', () {
      final x = _Ctx();
      x.c.simpanProfil(' Ani ', '');
      x.c.simpanProfil('', 'a@b.c');
      x.c.simpanProfil('', '');
      expect(x.log, ['nama:Ani', 'email:a@b.c']);
      x.c.dispose();
    });

    test(
      'ubahFoto sukses: pesan unggah, foto diperbarui, pesan sukses',
      () async {
        final x = _Ctx();
        final pesan = <PesanAkun>[];
        await x.c.ubahFoto(SumberFoto.kamera, saatPesan: pesan.add);
        expect(pesan.map((p) => p.teks), [
          'Mengunggah foto profil...',
          'Foto profil berhasil diperbarui.',
        ]);
        expect(pesan.last.jenis, JenisPesanAkun.sukses);
        expect(x.log, ['foto:https://x/foto.jpg']);
        expect(x.c.sedangMengunggahFoto, isFalse);
        x.c.dispose();
      },
    );

    test('ubahFoto sukses tanpa URL: foto tidak diubah', () async {
      final x = _Ctx();
      x.repo.hasilFoto = const Sukses<String?>(null);
      await x.c.ubahFoto(SumberFoto.kamera, saatPesan: (_) {});
      expect(x.log, isEmpty);
      x.c.dispose();
    });

    test('ubahFoto gagal: pesan server atau teks bawaan', () async {
      final x = _Ctx();
      x.repo.hasilFoto = const Gagal('');
      final pesan = <PesanAkun>[];
      await x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
      expect(pesan.last.teks, 'Gagal mengunggah foto profil.');
      expect(pesan.last.jenis, JenisPesanAkun.galat);

      x.repo.hasilFoto = const Gagal('Format salah');
      pesan.clear();
      await x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
      expect(pesan.last.teks, 'Format salah');
      x.c.dispose();
    });

    test(
      'izin ditolak: teks sesuai sumber dan aksi Pengaturan bila permanen',
      () async {
        final x = _Ctx();
        final pesan = <PesanAkun>[];

        x.foto.izin = StatusIzinFoto.ditolak;
        await x.c.ubahFoto(SumberFoto.kamera, saatPesan: pesan.add);
        expect(pesan.last.teks, 'Izin kamera diperlukan untuk mengambil foto.');
        expect(pesan.last.denganAksiPengaturan, isFalse);

        await x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
        expect(pesan.last.teks, 'Izin galeri diperlukan untuk memilih foto.');

        x.foto.izin = StatusIzinFoto.ditolakPermanen;
        await x.c.ubahFoto(SumberFoto.kamera, saatPesan: pesan.add);
        expect(
          pesan.last.teks,
          'Izin kamera ditolak permanen. Aktifkan di Pengaturan aplikasi.',
        );
        expect(pesan.last.denganAksiPengaturan, isTrue);

        await x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
        expect(
          pesan.last.teks,
          'Izin galeri ditolak permanen. Aktifkan di Pengaturan aplikasi.',
        );

        await x.c.bukaPengaturan();
        expect(x.foto.pengaturan, 1);
        x.c.dispose();
      },
    );

    test('pemilih dibatalkan: tidak ada pesan', () async {
      final x = _Ctx();
      x.foto.path = null;
      final pesan = <PesanAkun>[];
      await x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
      expect(pesan, isEmpty);
      x.c.dispose();
    });

    test(
      'dibuang di tengah unggah: tidak ada pesan dan foto tidak diubah',
      () async {
        final x = _Ctx();
        final pesan = <PesanAkun>[];
        final f = x.c.ubahFoto(SumberFoto.galeri, saatPesan: pesan.add);
        x.c.dispose();
        await f;
        expect(x.log, isEmpty);
        expect(
          pesan.map((p) => p.teks),
          isNot(contains('Foto profil berhasil diperbarui.')),
        );
      },
    );
  });

  group('HapusAkunController', () {
    test('password kosong ditolak tanpa memanggil server', () async {
      final repo = _Repo();
      final c = HapusAkunController(HapusAkun(repo));
      expect(await c.hapus(''), isFalse);
      expect(c.pesanGalat, 'Password wajib diisi.');
      expect(c.sedangMemproses, isFalse);
      expect(repo.log, isEmpty);
      c.dispose();
    });

    test('sukses mengembalikan true', () async {
      final repo = _Repo();
      final c = HapusAkunController(HapusAkun(repo));
      expect(await c.hapus('rahasia'), isTrue);
      expect(repo.log, ['hapus:rahasia']);
      c.dispose();
    });

    test(
      'ditolak server: pesan tampil dan dialog tetap bisa dicoba lagi',
      () async {
        final repo = _Repo()..hasilHapus = const Gagal('Password salah.');
        final c = HapusAkunController(HapusAkun(repo));
        final status = <bool>[];
        c.addListener(() => status.add(c.sedangMemproses));
        expect(await c.hapus('x'), isFalse);
        expect(status, [true, false]);
        expect(c.pesanGalat, 'Password salah.');

        repo.hasilHapus = const Sukses<void>(null);
        expect(await c.hapus('benar'), isTrue);
        c.dispose();
      },
    );
  });

  group('DialogHapusAkun', () {
    final hasil = <bool?>[];

    Future<_Repo> buka(WidgetTester tester, _Repo repo) async {
      hasil.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => hasil.add(
                await tampilkanDialogHapusAkun(context, hapus: HapusAkun(repo)),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets(
      'password kosong menampilkan galat; server menolak menjaga dialog',
      (tester) async {
        final repo = await buka(
          tester,
          _Repo()..hasilHapus = const Gagal('Password salah.'),
        );
        expect(find.text('Hapus Akun?'), findsOneWidget);

        await tester.tap(find.text('HAPUS AKUN'));
        await tester.pump();
        expect(find.text('Password wajib diisi.'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('input_password_hapus_akun')),
          'salah',
        );
        await tester.tap(find.text('HAPUS AKUN'));
        await tester.pumpAndSettle();
        expect(find.text('Password salah.'), findsOneWidget);
        expect(find.text('Hapus Akun?'), findsOneWidget);
        expect(repo.log, ['hapus:salah']);
      },
    );

    testWidgets('sukses menutup dialog; BATAL menutup tanpa hasil', (
      tester,
    ) async {
      final repo = await buka(tester, _Repo());
      await tester.enterText(
        find.byKey(const Key('input_password_hapus_akun')),
        'benar',
      );
      await tester.tap(find.text('HAPUS AKUN'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Akun?'), findsNothing);
      expect(repo.log, ['hapus:benar']);
      expect(hasil, [true]);

      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BATAL'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Akun?'), findsNothing);
      expect(hasil, [true, false]);
    });
  });
}
