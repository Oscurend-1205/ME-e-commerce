import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/keranjang/domain/keranjang_repository.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/tambah_ke_keranjang.dart';
import 'package:fashion_store/fitur/rincian_produk/domain/aturan_rincian_produk.dart';
import 'package:fashion_store/fitur/rincian_produk/domain/rincian_produk_repository.dart';
import 'package:fashion_store/fitur/rincian_produk/domain/usecases/muat_rincian_produk.dart';
import 'package:fashion_store/fitur/rincian_produk/presentation/rincian_produk_controller.dart';
import 'package:fashion_store/models/keranjang.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter_test/flutter_test.dart';

class _RincianProdukRepoPalsu implements RincianProdukRepository {
  Hasil<Produk>? hasilMuat;

  @override
  Future<Hasil<Produk>> muat(int id) async =>
      hasilMuat ?? const Gagal('Tidak disetel');
}

class _KeranjangRepoPalsu implements KeranjangRepository {
  Hasil<void> hasilTambah = const Sukses<void>(null);
  int? terakhirProdukId;
  int? terakhirVarianId;
  int? terakhirJumlah;

  @override
  Future<Hasil<void>> tambah({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    terakhirProdukId = produkId;
    terakhirVarianId = varianId;
    terakhirJumlah = jumlah;
    return hasilTambah;
  }

  @override
  Future<Hasil<DataKeranjang>> ambil() async =>
      const Gagal('Tidak dipakai di tes ini');

  @override
  Future<Hasil<List<Produk>>> semuaProduk() async =>
      const Gagal('Tidak dipakai di tes ini');

  @override
  Future<Hasil<Produk>> rincianProduk(int id) async =>
      const Gagal('Tidak dipakai di tes ini');

  @override
  Future<Hasil<void>> ubahJumlah(int itemId, int jumlah) async =>
      const Gagal('Tidak dipakai di tes ini');

  @override
  Future<Hasil<void>> ubahVarian(
    int itemId, {
    required int varianId,
    required int jumlah,
  }) async => const Gagal('Tidak dipakai di tes ini');

  @override
  Future<Hasil<void>> hapus(int itemId) async =>
      const Gagal('Tidak dipakai di tes ini');
}

Produk _contohProduk({
  List<Varian>? varian,
  bool tersedia = true,
  int stok = 10,
}) {
  return Produk(
    id: 7,
    nama: 'Kemeja Linen',
    harga: 250000,
    kategori: 'Atasan',
    stok: stok,
    tersedia: tersedia,
    bahan: 'Linen',
    merek: 'ME',
    varian: varian,
  );
}

void main() {
  group('AturanRincianProduk', () {
    test('varianAwal memilih varian pertama yang berstok', () {
      final vHabis = Varian(id: 1, ukuran: 'S', warna: 'Hitam', stok: 0);
      final vAda = Varian(id: 2, ukuran: 'M', warna: 'Hitam', stok: 4);
      final p = _contohProduk(varian: [vHabis, vAda]);
      expect(AturanRincianProduk.varianAwal(p)?.id, 2);
    });

    test('varianAwal fallback ke varian pertama bila semua habis', () {
      final v1 = Varian(id: 1, ukuran: 'S', warna: 'Hitam', stok: 0);
      final v2 = Varian(id: 2, ukuran: 'M', warna: 'Hitam', stok: 0);
      final p = _contohProduk(varian: [v1, v2]);
      expect(AturanRincianProduk.varianAwal(p)?.id, 1);
    });

    test(
      'tolakJumlah menolak < 1 dengan string kosong dan > maks dengan pesan',
      () {
        expect(AturanRincianProduk.tolakJumlah(0, 5), '');
        expect(AturanRincianProduk.tolakJumlah(3, 5), isNull);
        expect(
          AturanRincianProduk.tolakJumlah(6, 5),
          'Jumlah maksimal sesuai stok varian (5).',
        );
      },
    );
  });

  group('RincianProdukController', () {
    late _RincianProdukRepoPalsu repoProduk;
    late _KeranjangRepoPalsu repoKeranjang;
    bool sudahLogin = true;
    int sinkronCount = 0;

    setUp(() {
      repoProduk = _RincianProdukRepoPalsu();
      repoKeranjang = _KeranjangRepoPalsu();
      sudahLogin = true;
      sinkronCount = 0;
    });

    RincianProdukController buatController() => RincianProdukController(
      produkId: 7,
      muat: MuatRincianProduk(repoProduk),
      tambah: TambahKeKeranjang(repoKeranjang),
      sudahLogin: () => sudahLogin,
      sinkronkanKeranjang: () => sinkronCount++,
    );

    test('muat berhasil memilih varian berstok pertama', () async {
      final v1 = Varian(id: 1, ukuran: 'S', warna: 'Putih', stok: 0);
      final v2 = Varian(id: 2, ukuran: 'M', warna: 'Putih', stok: 5);
      repoProduk.hasilMuat = Sukses(_contohProduk(varian: [v1, v2]));

      final c = buatController();
      await c.muat();

      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.varianTerpilih?.id, 2);
      expect(c.bisaBeli, isTrue);
      c.dispose();
    });

    test('muat 404 menjadi keadaan kosong, galat lain menjadi galat', () async {
      repoProduk.hasilMuat = const Gagal('Tidak ditemukan', kode: '404');
      final c = buatController();
      await c.muat();
      expect(c.keadaan, KeadaanMuat.kosong);

      repoProduk.hasilMuat = const Gagal('Timeout', kode: 'TIMEOUT');
      await c.muat();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'Timeout');
      c.dispose();
    });

    test('ubahJumlah memvalidasi batas stok varian', () async {
      final v = Varian(id: 2, ukuran: 'M', warna: 'Putih', stok: 2);
      repoProduk.hasilMuat = Sukses(_contohProduk(varian: [v]));
      final c = buatController();
      await c.muat();

      expect(c.ubahJumlah(0), isNull);
      expect(c.jumlah, 1);
      expect(c.ubahJumlah(2), isNull);
      expect(c.jumlah, 2);
      expect(c.ubahJumlah(3), 'Jumlah maksimal sesuai stok varian (2).');
      expect(c.jumlah, 2);
      c.dispose();
    });

    test(
      'tambahKeKeranjang memeriksa login, varian, stok, lalu memanggil repo',
      () async {
        final vHabis = Varian(id: 1, ukuran: 'S', warna: 'Putih', stok: 0);
        final vAda = Varian(id: 2, ukuran: 'M', warna: 'Putih', stok: 3);
        repoProduk.hasilMuat = Sukses(_contohProduk(varian: [vHabis, vAda]));
        final c = buatController();

        sudahLogin = false;
        final rLogin = await c.tambahKeKeranjang();
        expect(rLogin.jenis, JenisHasilTambah.perluLogin);

        sudahLogin = true;
        final rBelum = await c.tambahKeKeranjang();
        expect(rBelum.jenis, JenisHasilTambah.belumPilihVarian);

        await c.muat();
        c.pilihVarian(vHabis);
        final rHabis = await c.tambahKeKeranjang();
        expect(rHabis.jenis, JenisHasilTambah.varianHabis);

        c.pilihVarian(vAda);
        c.ubahJumlah(2);
        final rSukses = await c.tambahKeKeranjang();
        expect(rSukses.jenis, JenisHasilTambah.berhasil);
        expect(repoKeranjang.terakhirProdukId, 7);
        expect(repoKeranjang.terakhirVarianId, 2);
        expect(repoKeranjang.terakhirJumlah, 2);
        expect(sinkronCount, 1);

        repoKeranjang.hasilTambah = const Gagal('Gagal server');
        final rGagal = await c.tambahKeKeranjang();
        expect(rGagal.jenis, JenisHasilTambah.gagal);
        expect(rGagal.pesan, 'Gagal server');
        c.dispose();
      },
    );
  });
}
