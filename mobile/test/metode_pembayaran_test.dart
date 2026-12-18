import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/metode_pembayaran/domain/metode_pembayaran_repository.dart';
import 'package:fashion_store/fitur/metode_pembayaran/domain/usecases/muat_metode_pembayaran.dart';
import 'package:fashion_store/fitur/metode_pembayaran/presentation/metode_pembayaran_controller.dart';
import 'package:fashion_store/models/metode_pembayaran.dart';
import 'package:flutter_test/flutter_test.dart';

MetodePembayaran _m(int id, String kode) =>
    MetodePembayaran(id: id, kode: kode, nama: 'Metode $id');

class _Repo implements MetodePembayaranRepository {
  Hasil<List<MetodePembayaran>> hasil = Sukses([
    _m(1, 'midtrans'),
    _m(2, 'tunai_di_tempat'),
    _m(3, 'transfer'),
  ]);
  int panggilan = 0;

  @override
  Future<Hasil<List<MetodePembayaran>>> daftar() async {
    panggilan++;
    return hasil;
  }
}

MetodePembayaranController _buat(_Repo r) =>
    MetodePembayaranController(muat: MuatMetodePembayaran(r));

void main() {
  test('muat berhasil: daftar terisi, metode pertama terpilih', () async {
    final c = _buat(_Repo());
    await c.muat();
    expect(c.daftar, hasLength(3));
    expect(c.terpilih!.kode, 'midtrans');
    expect(c.sedangMemuat, isFalse);
    expect(c.pesanGalat, isNull);
  });

  test('sedangMemuat aktif selama pemuatan', () async {
    final c = _buat(_Repo());
    final status = <bool>[];
    c.addListener(() => status.add(c.sedangMemuat));
    await c.muat();
    expect(status, [true, false]);
  });

  test('pilih mengganti metode terpilih', () async {
    final c = _buat(_Repo());
    await c.muat();
    c.pilih(1);
    expect(c.terpilih!.kode, 'tunai_di_tempat');
  });

  test('gagal: pesan galat dari server; pesan bawaan bila kosong', () async {
    final repo = _Repo()..hasil = const Gagal('Server sibuk');
    final c = _buat(repo);
    await c.muat();
    expect(c.pesanGalat, 'Server sibuk');
    expect(c.terpilih, isNull);

    repo.hasil = const Gagal('');
    await c.muat();
    expect(c.pesanGalat, 'Gagal memuat metode pembayaran.');
  });

  test('muat ulang yang sukses menghapus galat sebelumnya', () async {
    final repo = _Repo()..hasil = const Gagal('x');
    final c = _buat(repo);
    await c.muat();
    repo.hasil = Sukses([_m(1, 'midtrans')]);
    await c.muat();
    expect(c.pesanGalat, isNull);
    expect(c.daftar, hasLength(1));
  });

  test(
    'indeks terpilih di luar jangkauan setelah muat ulang dikembalikan ke awal',
    () async {
      final repo = _Repo();
      final c = _buat(repo);
      await c.muat();
      c.pilih(2);

      repo.hasil = Sukses([_m(1, 'midtrans')]);
      await c.muat();

      expect(c.indeksDipilih, 0);
      expect(c.terpilih!.id, 1);
    },
  );

  test('daftar kosong: tidak ada metode terpilih', () async {
    final repo = _Repo()..hasil = const Sukses([]);
    final c = _buat(repo);
    await c.muat();
    expect(c.terpilih, isNull);
    expect(c.pesanGalat, isNull);
  });

  test('dispose saat memuat tidak melempar', () async {
    final c = _buat(_Repo());
    final f = c.muat();
    c.dispose();
    await f;
  });
}
