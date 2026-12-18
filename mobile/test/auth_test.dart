import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/auth/domain/auth_repository.dart';
import 'package:fashion_store/fitur/auth/domain/sesi_pengguna.dart';
import 'package:fashion_store/fitur/auth/domain/usecases/daftar_akun.dart';
import 'package:fashion_store/fitur/auth/domain/usecases/lengkapi_profil.dart';
import 'package:fashion_store/fitur/auth/domain/usecases/masuk_dengan_email.dart';
import 'package:fashion_store/fitur/auth/domain/usecases/masuk_dengan_google.dart';
import 'package:fashion_store/fitur/auth/domain/usecases/reset_password.dart';
import 'package:fashion_store/fitur/auth/presentation/auth_controller.dart';
import 'package:fashion_store/fitur/auth/presentation/halaman_login.dart';
import 'package:fashion_store/fitur/auth/presentation/lengkapi_profil_controller.dart';
import 'package:fashion_store/fitur/auth/presentation/lupa_password_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _sesi = SesiPengguna(
  pelangganId: 1,
  token: 'tok',
  nama: 'Ani',
  email: 'ani@contoh.id',
);

class _Repo implements AuthRepository {
  Hasil<HasilAutentikasi> hasilMasuk = const Sukses(
    HasilAutentikasi(sesi: _sesi, pesan: 'Login berhasil'),
  );
  Hasil<HasilAutentikasi> hasilGoogle = const Sukses(
    HasilAutentikasi(sesi: _sesi, pelangganBaru: true),
  );
  Hasil<String> hasilKirim = const Sukses('Kode dikirim');
  Hasil<String> hasilReset = const Sukses('Password diganti');
  Hasil<void> hasilProfil = const Sukses<void>(null);

  Map<String, String> terakhir = {};

  @override
  Future<Hasil<HasilAutentikasi>> masuk({
    required String email,
    required String password,
  }) async {
    terakhir = {'email': email, 'password': password};
    return hasilMasuk;
  }

  @override
  Future<Hasil<HasilAutentikasi>> daftar({
    required String nama,
    required String email,
    required String password,
    required String noTelp,
  }) async {
    terakhir = {'nama': nama, 'email': email, 'noTelp': noTelp};
    return hasilMasuk;
  }

  @override
  Future<Hasil<HasilAutentikasi>> masukGoogle(String idToken) async {
    terakhir = {'idToken': idToken};
    return hasilGoogle;
  }

  @override
  Future<Hasil<String>> kirimKodeReset(String email) async {
    terakhir = {'email': email};
    return hasilKirim;
  }

  @override
  Future<Hasil<String>> resetPassword({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  }) async {
    terakhir = {'email': email, 'kode': kode};
    return hasilReset;
  }

  @override
  Future<Hasil<void>> perbaruiProfil({
    required String nama,
    required String noTelp,
  }) async {
    terakhir = {'nama': nama, 'noTelp': noTelp};
    return hasilProfil;
  }
}

class _Google implements PenyediaTokenGoogle {
  Hasil<String> hasil = const Sukses('id-token');

  @override
  Future<Hasil<String>> ambilIdToken() async => hasil;
}

AuthController _buat(
  _Repo repo,
  _Google google, {
  List<SesiPengguna>? disimpan,
  void Function()? saatSinkron,
}) => AuthController(
  masuk: MasukDenganEmail(repo),
  daftar: DaftarAkun(repo),
  google: MasukDenganGoogle(repo, google),
  simpanSesi: (s) => disimpan?.add(s),
  sinkronkanTas: () async => saatSinkron?.call(),
);

void main() {
  group('MasukDenganGoogle', () {
    test('sukses: token diteruskan ke server', () async {
      final repo = _Repo();
      final hasil = await MasukDenganGoogle(repo, _Google())(
        label: 'Login Google',
      );
      expect((hasil as Sukses<HasilAutentikasi>).data.pelangganBaru, isTrue);
      expect(repo.terakhir['idToken'], 'id-token');
    });

    test('dibatalkan: pesan diberi label', () async {
      final g = _Google()
        ..hasil = const Gagal('canceled', kode: MasukDenganGoogle.kodeBatal);
      final hasil = await MasukDenganGoogle(_Repo(), g)(label: 'Login Google');
      expect(
        (hasil as Gagal<HasilAutentikasi>).pesan,
        'Login Google dibatalkan atau gagal: canceled',
      );
    });

    test('tanpa token: pesan apa adanya', () async {
      final g = _Google()
        ..hasil = const Gagal(
          'Token Google tidak tersedia.',
          kode: MasukDenganGoogle.kodeTanpaToken,
        );
      final hasil = await MasukDenganGoogle(_Repo(), g)(label: 'X');
      expect(
        (hasil as Gagal<HasilAutentikasi>).pesan,
        'Token Google tidak tersedia.',
      );
    });

    test(
      'server menolak dengan pesan kosong: pakai pesan bawaan berlabel',
      () async {
        final repo = _Repo()..hasilGoogle = const Gagal('');
        final hasil = await MasukDenganGoogle(repo, _Google())(
          label: 'Daftar dengan Google',
        );
        expect(
          (hasil as Gagal<HasilAutentikasi>).pesan,
          'Daftar dengan Google gagal.',
        );
      },
    );
  });

  group('AuthController', () {
    test('masuk sukses: simpan sesi + sinkron tas; email dipangkas', () async {
      final repo = _Repo();
      final disimpan = <SesiPengguna>[];
      var sinkron = 0;
      final c = _buat(
        repo,
        _Google(),
        disimpan: disimpan,
        saatSinkron: () => sinkron++,
      );

      final hasil = await c.masuk('  ani@contoh.id ', 'rahasia');

      expect(hasil, isA<Sukses<HasilAutentikasi>>());
      expect(repo.terakhir['email'], 'ani@contoh.id');
      expect(disimpan.single.token, 'tok');
      expect(sinkron, 1);
      expect(c.sedangMemproses, isFalse);
    });

    test('masuk gagal: sesi tidak disimpan', () async {
      final repo = _Repo()..hasilMasuk = const Gagal('Password salah');
      final disimpan = <SesiPengguna>[];
      final c = _buat(repo, _Google(), disimpan: disimpan);

      final hasil = await c.masuk('a@b.c', 'x');

      expect((hasil as Gagal<HasilAutentikasi>).pesan, 'Password salah');
      expect(disimpan, isEmpty);
      expect(c.sedangMemproses, isFalse);
    });

    test('daftar menyimpan sesi tetapi tidak menyinkronkan tas', () async {
      final repo = _Repo();
      final disimpan = <SesiPengguna>[];
      var sinkron = 0;
      final c = _buat(
        repo,
        _Google(),
        disimpan: disimpan,
        saatSinkron: () => sinkron++,
      );

      await c.daftar(
        nama: ' Ani ',
        email: 'a@b.c',
        password: 'x',
        noTelp: ' 0812 ',
      );

      expect(repo.terakhir['nama'], 'Ani');
      expect(repo.terakhir['noTelp'], '0812');
      expect(disimpan, hasLength(1));
      expect(sinkron, 0);
    });

    test(
      'Google: akun baru ditandai, sesi tersimpan, tas disinkronkan',
      () async {
        final disimpan = <SesiPengguna>[];
        var sinkron = 0;
        final c = _buat(
          _Repo(),
          _Google(),
          disimpan: disimpan,
          saatSinkron: () => sinkron++,
        );

        final hasil = await c.denganGoogle(label: 'Login Google');

        expect((hasil as Sukses<HasilAutentikasi>).data.pelangganBaru, isTrue);
        expect(disimpan, hasLength(1));
        expect(sinkron, 1);
      },
    );

    test('sedangMemproses aktif selama proses', () async {
      final c = _buat(_Repo(), _Google());
      final status = <bool>[];
      c.addListener(() => status.add(c.sedangMemproses));
      await c.masuk('a@b.c', 'x');
      expect(status, [true, false]);
    });

    test('alihkanLihatPassword', () {
      final c = _buat(_Repo(), _Google());
      expect(c.lihatPassword, isFalse);
      c.alihkanLihatPassword();
      expect(c.lihatPassword, isTrue);
    });
  });

  group('LupaPasswordController', () {
    LupaPasswordController buat(_Repo r) => LupaPasswordController(
      kirim: KirimKodeReset(r),
      ganti: GantiPasswordDenganKode(r),
    );

    test(
      'kirim kode berhasil membuka langkah 2; gagal tetap di langkah 1',
      () async {
        final repo = _Repo();
        final c = buat(repo);

        repo.hasilKirim = const Gagal('Email tidak terdaftar');
        await c.kirimKode('a@b.c');
        expect(c.kodeTerkirim, isFalse);

        repo.hasilKirim = const Sukses('Kode dikirim');
        final hasil = await c.kirimKode(' a@b.c ');
        expect((hasil as Sukses<String>).data, 'Kode dikirim');
        expect(repo.terakhir['email'], 'a@b.c');
        expect(c.kodeTerkirim, isTrue);

        c.gantiEmail();
        expect(c.kodeTerkirim, isFalse);
      },
    );

    test('reset mengirim email dan kode yang dipangkas', () async {
      final repo = _Repo();
      final c = buat(repo);
      final hasil = await c.reset(
        email: ' a@b.c ',
        kode: ' 123456 ',
        password: 'baru1234',
        konfirmasiPassword: 'baru1234',
      );
      expect(hasil, isA<Sukses<String>>());
      expect(repo.terakhir, {'email': 'a@b.c', 'kode': '123456'});
      expect(c.sedangMemproses, isFalse);
    });
  });

  group('LengkapiProfilController', () {
    test('sukses: menyimpan sesi dengan nama & telepon baru', () async {
      final repo = _Repo();
      final disimpan = <SesiPengguna>[];
      final c = LengkapiProfilController(
        lengkapi: LengkapiProfil(repo),
        sesi: _sesi,
        simpanSesi: disimpan.add,
      );

      final hasil = await c.simpan(nama: ' Ani Baru ', noTelp: ' 0812 ');

      expect(hasil, isA<Sukses<SesiPengguna>>());
      expect(disimpan.single.nama, 'Ani Baru');
      expect(disimpan.single.noTelp, '0812');
      expect(disimpan.single.token, 'tok');
      expect(disimpan.single.email, 'ani@contoh.id');
    });

    test(
      'gagal: pesan bawaan bila server tak memberi pesan; sesi tidak disimpan',
      () async {
        final repo = _Repo()..hasilProfil = const Gagal('');
        final disimpan = <SesiPengguna>[];
        final c = LengkapiProfilController(
          lengkapi: LengkapiProfil(repo),
          sesi: _sesi,
          simpanSesi: disimpan.add,
        );

        final hasil = await c.simpan(nama: 'A', noTelp: '1');

        expect((hasil as Gagal<SesiPengguna>).pesan, 'Gagal menyimpan profil.');
        expect(disimpan, isEmpty);
        expect(c.sedangMemproses, isFalse);
      },
    );
  });

  testWidgets('HalamanLogin: gagal masuk menampilkan pesan dari server', (
    tester,
  ) async {
    final repo = _Repo()..hasilMasuk = const Gagal('Email atau password salah');
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanLogin(repositori: repo, penyediaGoogle: _Google()),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'a@b.co');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    final tombol = find.widgetWithText(ElevatedButton, 'MASUK');
    expect(tombol, findsOneWidget);
    await tester.tap(tombol);
    await tester.pump();
    await tester.pump();
    expect(find.text('Email atau password salah'), findsOneWidget);
  });
}
