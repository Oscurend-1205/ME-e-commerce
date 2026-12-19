import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/katalog/domain/aturan_katalog.dart';
import 'package:fashion_store/fitur/katalog/domain/katalog_repository.dart';
import 'package:fashion_store/fitur/katalog/domain/usecases/muat_hero_banner.dart';
import 'package:fashion_store/fitur/katalog/domain/usecases/muat_jumlah_item_keranjang.dart';
import 'package:fashion_store/fitur/katalog/domain/usecases/muat_produk_katalog.dart';
import 'package:fashion_store/fitur/katalog/presentation/katalog_controller.dart';
import 'package:fashion_store/models/hero_banner.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter_test/flutter_test.dart';

class _KatalogRepoPalsu implements KatalogRepository {
  List<Produk>? cacheProduk;
  Hasil<List<Produk>> hasilProduk = const Sukses([]);
  List<HeroBannerModel> cacheBanner = [];
  List<HeroBannerModel>? hasilBanner;
  Hasil<int> hasilKeranjang = const Sukses(0);

  String? terakhirKategori;
  String? terakhirCari;

  @override
  List<Produk>? produkTersimpan({String? kategori, String? cari}) =>
      cacheProduk;

  @override
  Future<Hasil<List<Produk>>> muatProduk({
    String? kategori,
    String? cari,
    bool paksa = false,
  }) async {
    terakhirKategori = kategori;
    terakhirCari = cari;
    return hasilProduk;
  }

  @override
  List<HeroBannerModel> get heroBannerTersimpan => cacheBanner;

  @override
  Future<List<HeroBannerModel>?> muatHeroBanner() async => hasilBanner;

  @override
  Future<Hasil<int>> jumlahItemKeranjang() async => hasilKeranjang;
}

Produk _produk(
  int id, {
  String nama = 'Item',
  int harga = 200000,
  String kategori = 'Atasan',
  int stok = 50,
}) {
  return Produk(
    id: id,
    nama: nama,
    harga: harga,
    kategori: kategori,
    stok: stok,
    tersedia: true,
    bahan: 'Katun',
    merek: 'ME',
  );
}

void main() {
  group('AturanKatalog', () {
    test('pilihanAwal & pilihKategori memetakan story dan kategori', () {
      final beranda = AturanKatalog.pilihanAwal(modeJelajah: false);
      expect(beranda.story, 'Baru Tiba');
      expect(beranda.kategori, isNull);

      final jelajah = AturanKatalog.pilihanAwal(
        modeJelajah: true,
        storyAwal: 'Kulit & Tas',
      );
      expect(jelajah.story, 'Kulit & Tas');
      expect(jelajah.kategori, 'Aksesori');

      final kat = AturanKatalog.pilihKategori(
        'Aksesori',
        modeJelajah: true,
        storySaatIni: 'Atasan & Kemeja',
      );
      expect(kat.story, 'Aksesori');
      expect(kat.kategori, 'Aksesori');
    });

    test('saringStory Sale menyaring harga <= 150000 atau stok < 30', () {
      final daftar = [
        _produk(1, harga: 300000, stok: 50),
        _produk(2, harga: 150000, stok: 50),
        _produk(3, harga: 300000, stok: 10),
      ];
      final sale = AturanKatalog.saringStory('Sale', daftar);
      expect(sale.map((p) => p.id), [2, 3]);
    });

    test('produkBaruTiba mengurutkan ID terbesar dan membatasi jumlah', () {
      final daftar = List.generate(6, (i) => _produk(i + 1));
      final baru = AturanKatalog.produkBaruTiba(daftar, batas: 4);
      expect(baru.map((p) => p.id), [6, 5, 4, 3]);
    });

    test('filterDanUrut mengurutkan harga dan menyaring sub-kategori Pria', () {
      final p1 = _produk(1, nama: 'Kemeja Poplin', harga: 300000);
      final p2 = _produk(
        2,
        nama: 'Blazer Wol',
        harga: 500000,
        kategori: 'Outerwear',
      );
      final p3 = _produk(3, nama: 'Kemeja Linen', harga: 200000);

      final hasil = AturanKatalog.filterDanUrut(
        [p1, p2, p3],
        story: 'Pria',
        subKategoriWanita: 'SEMUA',
        subKategoriPria: 'KEMEJA & SHIRTING',
        urutan: 'HARGA: RENDAH KE TINGGI',
      );
      expect(hasil.map((p) => p.id), [3, 1]);
    });
  });

  group('KatalogController', () {
    late _KatalogRepoPalsu repo;
    int badgeKeranjang = 0;

    setUp(() {
      repo = _KatalogRepoPalsu();
      badgeKeranjang = 0;
    });

    KatalogController buat({bool modeJelajah = false, String? storyAwal}) =>
        KatalogController(
          modeJelajah: modeJelajah,
          storyAwal: storyAwal,
          muatProduk: MuatProdukKatalog(repo),
          muatHeroBanner: MuatHeroBanner(repo),
          muatJumlahKeranjang: MuatJumlahItemKeranjang(repo),
          onJumlahKeranjang: (n) => badgeKeranjang = n,
        );

    test('muatData memuat produk, banner, dan badge keranjang', () async {
      repo.hasilProduk = Sukses([_produk(1), _produk(2)]);
      repo.hasilBanner = const [
        HeroBannerModel(
          id: 1,
          judul: 'Banner',
          subjudul: 'Sub',
          koleksi: 'Kol',
          gambar: 'b.jpg',
          gambarUrl: '',
          urutan: 1,
        ),
      ];
      repo.hasilKeranjang = const Sukses(4);

      final c = buat(modeJelajah: false);
      await c.muatData();
      await Future<void>.delayed(Duration.zero);

      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.daftarProduk.length, 2);
      expect(c.daftarHeroBanner.length, 1);
      expect(badgeKeranjang, 4);
      c.dispose();
    });

    test('muatProduk kosong dan galat mengubah KeadaanMuat', () async {
      repo.hasilProduk = const Sukses([]);
      final c = buat();
      await c.muatProduk();
      expect(c.keadaan, KeadaanMuat.kosong);

      repo.hasilProduk = const Gagal('Jaringan putus', kode: 'TIMEOUT');
      await c.muatProduk();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'Jaringan putus');
      c.dispose();
    });

    test(
      'pilihStory di mode Jelajah mengirim kategori fungsional ke server',
      () async {
        repo.hasilProduk = Sukses([_produk(1, kategori: 'Aksesori')]);
        final c = buat(modeJelajah: true);
        c.pilihStory(const StoryKatalog('Kulit & Tas', 'Aksesori'));
        await Future<void>.delayed(Duration.zero);

        expect(c.storyTerpilih, 'Kulit & Tas');
        expect(repo.terakhirKategori, 'Aksesori');
        c.dispose();
      },
    );

    test(
      'setUrutan, setSubKategoriPria, dan setModeGrid memperbarui state',
      () {
        final c = buat();
        c.setUrutan('HARGA: TINGGI KE RENDAH');
        c.setSubKategoriPria('KNITWEAR');
        c.setModeGrid(false);

        expect(c.urutan, 'HARGA: TINGGI KE RENDAH');
        expect(c.subKategoriPria, 'KNITWEAR');
        expect(c.modeGrid, isFalse);
        c.dispose();
      },
    );

    test(
      'pilihStory sekali ketuk mengosongkan produk lama dan menjaga keadaan memuat sampai server merespons',
      () async {
        repo.hasilProduk = Sukses([_produk(1, kategori: 'Atasan')]);
        final c = buat(modeJelajah: true);
        await c.muatProduk();
        expect(c.keadaan, KeadaanMuat.berhasil);
        expect(c.daftarProduk.length, 1);

        repo.hasilProduk = Sukses([_produk(2, kategori: 'Bawahan')]);
        c.pilihStory(const StoryKatalog('Bawahan & Celana', 'Bawahan'));
        expect(c.keadaan, KeadaanMuat.memuat);
        expect(c.daftarProduk, isEmpty);

        await Future<void>.delayed(Duration.zero);
        expect(c.keadaan, KeadaanMuat.berhasil);
        expect(c.daftarProduk.single.id, 2);
        c.dispose();
      },
    );
  });
}
