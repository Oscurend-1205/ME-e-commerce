import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/produk_admin/domain/aturan_produk_admin.dart';
import 'package:fashion_store/fitur/produk_admin/domain/produk_admin_repository.dart';
import 'package:fashion_store/fitur/produk_admin/domain/usecases/hapus_produk.dart';
import 'package:fashion_store/fitur/produk_admin/domain/usecases/muat_daftar_produk.dart';
import 'package:fashion_store/fitur/produk_admin/domain/usecases/simpan_produk.dart';
import 'package:fashion_store/fitur/produk_admin/presentation/form_produk_controller.dart';
import 'package:fashion_store/fitur/produk_admin/presentation/produk_admin_controller.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter_test/flutter_test.dart';

Produk _p(int id, {List<Varian>? varian}) => Produk(
  id: id,
  nama: 'Kemeja $id',
  harga: 100000,
  kategori: 'Atasan',
  stok: 5,
  tersedia: true,
  bahan: 'Katun',
  merek: 'ME',
  varian: varian,
);

class _Repo implements ProdukAdminRepository {
  Hasil<List<Produk>> hasilDaftar = const Sukses<List<Produk>>([]);
  Hasil<void> hasilHapus = const Sukses<void>(null);
  Hasil<void> hasilSimpan = const Sukses<void>(null);
  int? idDihapus;
  int? idSimpan;
  Map<String, dynamic>? payload;
  bool simpanDipanggil = false;

  @override
  Future<Hasil<List<Produk>>> daftar() async => hasilDaftar;

  @override
  Future<Hasil<void>> hapus(int id) async {
    idDihapus = id;
    return hasilHapus;
  }

  @override
  Future<Hasil<void>> simpan(int? id, Map<String, dynamic> payload) async {
    simpanDipanggil = true;
    idSimpan = id;
    this.payload = payload;
    return hasilSimpan;
  }
}

FormProdukInput _input({
  String harga = ' 150000 ',
  String deskripsi = '  ',
  String gambar = '',
  List<VarianInput>? varian,
}) => FormProdukInput(
  nama: ' Kaos ',
  harga: harga,
  kategori: 'Atasan',
  bahan: 'Katun',
  merek: 'ME',
  deskripsi: deskripsi,
  gambar: gambar,
  tersedia: true,
  varian:
      varian ?? const [VarianInput(ukuran: ' S ', warna: 'Hitam', stok: ' 3 ')],
);

void main() {
  group('AturanProdukAdmin', () {
    test('wajib', () {
      expect(AturanProdukAdmin.wajib(null), 'Wajib diisi.');
      expect(AturanProdukAdmin.wajib('  '), 'Wajib diisi.');
      expect(AturanProdukAdmin.wajib('a'), isNull);
    });

    test('angkaPositif', () {
      expect(AturanProdukAdmin.angkaPositif('0'), isNotNull);
      expect(AturanProdukAdmin.angkaPositif('abc'), isNotNull);
      expect(AturanProdukAdmin.angkaPositif(null), isNotNull);
      expect(AturanProdukAdmin.angkaPositif(' 1 '), isNull);
    });

    test('stokValid', () {
      expect(AturanProdukAdmin.stokValid('-1'), isNotNull);
      expect(AturanProdukAdmin.stokValid(''), isNotNull);
      expect(AturanProdukAdmin.stokValid('0'), isNull);
    });

    test('periksaVarian', () {
      expect(
        AturanProdukAdmin.periksaVarian(const []),
        AturanProdukAdmin.pesanVarianKosong,
      );
      expect(
        AturanProdukAdmin.periksaVarian(const [
          VarianInput(ukuran: ' ', warna: 'x', stok: '1'),
        ]),
        AturanProdukAdmin.pesanVarianTidakLengkap,
      );
      expect(
        AturanProdukAdmin.periksaVarian(const [
          VarianInput(ukuran: 'S', warna: 'x', stok: 'a'),
        ]),
        AturanProdukAdmin.pesanVarianTidakLengkap,
      );
      expect(
        AturanProdukAdmin.periksaVarian(const [
          VarianInput(ukuran: 'S', warna: 'x', stok: '2'),
        ]),
        isNull,
      );
    });

    test('bangunPayload memangkas teks, deskripsi kosong jadi null', () {
      final p = AturanProdukAdmin.bangunPayload(_input());
      expect(p['nama'], 'Kaos');
      expect(p['harga'], 150000);
      expect(p['deskripsi'], isNull);
      expect(p.containsKey('gambar'), isFalse);
      expect(p['varian'], [
        {'ukuran': 'S', 'warna': 'Hitam', 'stok': 3},
      ]);
    });

    test('bangunPayload menyertakan gambar dan id varian', () {
      final p = AturanProdukAdmin.bangunPayload(
        _input(
          gambar: ' 37.jpg ',
          deskripsi: ' hai ',
          varian: const [
            VarianInput(id: 9, ukuran: 'M', warna: 'Putih', stok: '0'),
          ],
        ),
      );
      expect(p['gambar'], '37.jpg');
      expect(p['deskripsi'], 'hai');
      expect((p['varian'] as List).first['id'], 9);
    });

    test('pesanGalat', () {
      expect(AturanProdukAdmin.pesanGalat('gagal', null), ['gagal']);
      expect(AturanProdukAdmin.pesanGalat('gagal', const {}), ['gagal']);
      expect(
        AturanProdukAdmin.pesanGalat('gagal', {
          'nama': ['a', 'b'],
          'harga': 'x',
        }),
        ['nama: a, b', 'harga: x'],
      );
    });
  });

  group('use case', () {
    test('SimpanProduk meneruskan id dan payload', () async {
      final repo = _Repo();
      await SimpanProduk(repo)(_input(), id: 4);
      expect(repo.idSimpan, 4);
      expect(repo.payload!['harga'], 150000);
      await SimpanProduk(repo)(_input());
      expect(repo.idSimpan, isNull);
    });

    test('HapusProduk dan MuatDaftarProduk', () async {
      final repo = _Repo()..hasilDaftar = Sukses([_p(1)]);
      expect(await HapusProduk(repo)(7), isA<Sukses<void>>());
      expect(repo.idDihapus, 7);
      final h = await MuatDaftarProduk(repo)();
      expect((h as Sukses<List<Produk>>).data, hasLength(1));
    });
  });

  group('ProdukAdminController', () {
    ProdukAdminController buat(_Repo r) =>
        ProdukAdminController(muat: MuatDaftarProduk(r), hapus: HapusProduk(r));

    test('awal memuat, lalu berhasil', () async {
      final repo = _Repo()..hasilDaftar = Sukses([_p(1), _p(2)]);
      final c = buat(repo);
      expect(c.keadaan, KeadaanMuat.memuat);
      await c.muat();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.daftarProduk, hasLength(2));
      c.dispose();
    });

    test('daftar kosong -> kosong', () async {
      final c = buat(_Repo());
      await c.muat();
      expect(c.keadaan, KeadaanMuat.kosong);
      c.dispose();
    });

    test('gagal -> galat dengan jenis dari kode', () async {
      final repo = _Repo()
        ..hasilDaftar = const Gagal(
          'Tidak ada internet',
          kode: 'NO_CONNECTION',
        );
      final c = buat(repo);
      await c.muat();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.jenisGalat, JenisGalat.tidakAdaSambungan);
      expect(c.pesanGalat, 'Tidak ada internet');
      c.dispose();
    });

    test('hapus menandai id diproses lalu membersihkannya', () async {
      final repo = _Repo();
      final c = buat(repo);
      final f = c.hapus(_p(3));
      expect(c.idSedangDiproses, 3);
      final hasil = await f;
      expect(hasil, isA<Sukses<void>>());
      expect(c.idSedangDiproses, isNull);
      expect(repo.idDihapus, 3);
      c.dispose();
    });

    test('hapus gagal mengembalikan Gagal', () async {
      final repo = _Repo()..hasilHapus = const Gagal('Ditolak');
      final c = buat(repo);
      expect(await c.hapus(_p(3)), isA<Gagal<void>>());
      c.dispose();
    });

    test('tidak notify setelah dispose', () async {
      final repo = _Repo();
      final c = buat(repo);
      final f = c.muat();
      c.dispose();
      await f; // tidak boleh melempar
    });
  });

  group('FormProdukController', () {
    FormProdukController buat(_Repo r, {Produk? produk}) =>
        FormProdukController(produk: produk, simpan: SimpanProduk(r));

    test('mode tambah: satu baris varian kosong, stok 0', () {
      final c = buat(_Repo());
      expect(c.modeUbah, isFalse);
      expect(c.daftarVarian, hasLength(1));
      expect(c.daftarVarian.first.stok.text, '0');
      expect(c.tersedia, isTrue);
      c.dispose();
    });

    test('mode ubah memuat isi produk dan varian', () {
      final c = buat(
        _Repo(),
        produk: _p(
          5,
          varian: [Varian(id: 11, ukuran: 'L', warna: 'Biru', stok: 4)],
        ),
      );
      expect(c.modeUbah, isTrue);
      expect(c.nama.text, 'Kemeja 5');
      expect(c.harga.text, '100000');
      expect(c.daftarVarian.single.id, 11);
      expect(c.daftarVarian.single.stok.text, '4');
      c.dispose();
    });

    test('tambah/hapus baris varian dan ubahTersedia', () {
      final c = buat(_Repo());
      var n = 0;
      c.addListener(() => n++);
      c.tambahBarisVarian();
      expect(c.daftarVarian, hasLength(2));
      c.hapusBarisVarian(0);
      expect(c.daftarVarian, hasLength(1));
      c.ubahTersedia(false);
      expect(c.tersedia, isFalse);
      expect(n, 3);
      c.dispose();
    });

    test('galatVarian mendeteksi baris belum lengkap', () {
      final c = buat(_Repo());
      expect(c.galatVarian(), AturanProdukAdmin.pesanVarianTidakLengkap);
      c.daftarVarian.first.ukuran.text = 'S';
      c.daftarVarian.first.warna.text = 'Hitam';
      expect(c.galatVarian(), isNull);
      c.dispose();
    });

    test('simpan mode tambah vs ubah', () async {
      final repo = _Repo();
      final c = buat(repo);
      c.nama.text = 'Kaos';
      c.harga.text = '99000';
      c.daftarVarian.first.ukuran.text = 'S';
      c.daftarVarian.first.warna.text = 'Hitam';
      final f = c.simpan();
      expect(c.sedangMenyimpan, isTrue);
      expect(await f, isA<Sukses<void>>());
      expect(c.sedangMenyimpan, isFalse);
      expect(repo.idSimpan, isNull);
      expect(repo.payload!['harga'], 99000);
      c.dispose();

      final repo2 = _Repo()..hasilSimpan = const Gagal('x', errors: {'a': 'b'});
      final c2 = buat(
        repo2,
        produk: _p(
          8,
          varian: [Varian(id: 1, ukuran: 'S', warna: 'A', stok: 1)],
        ),
      );
      final hasil = await c2.simpan();
      expect(repo2.idSimpan, 8);
      expect((hasil as Gagal<void>).errors, {'a': 'b'});
      c2.dispose();
    });
  });
}
