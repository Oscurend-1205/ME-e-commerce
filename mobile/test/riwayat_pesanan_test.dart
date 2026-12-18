import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/domain/kategori_pesanan.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/domain/riwayat_pesanan_repository.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/domain/usecases/beli_lagi.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/domain/usecases/muat_riwayat_pesanan.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/domain/usecases/periksa_pembayaran_tertunda.dart';
import 'package:fashion_store/fitur/riwayat_pesanan/presentation/riwayat_pesanan_controller.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:flutter_test/flutter_test.dart';

DetailPesanan _detail({
  String nama = 'Kemeja',
  int? produkId = 1,
  int? varianId = 2,
  int jumlah = 1,
}) => DetailPesanan(
  id: 1,
  produkId: produkId,
  varianId: varianId,
  namaProduk: nama,
  ukuran: 'M',
  warna: 'Hitam',
  hargaSatuan: 100000,
  jumlah: jumlah,
  subtotal: 100000 * jumlah,
);

Pesanan _pesanan(
  int id,
  String status, {
  String? kurir,
  String? snapToken,
  List<DetailPesanan>? detail,
}) => Pesanan(
  id: id,
  nomorPesanan: 'ME-$id',
  status: status,
  subtotal: 100000,
  ongkir: 10000,
  total: 110000,
  namaPenerima: 'Ani',
  alamat: 'Jl. Contoh',
  namaKurir: kurir,
  snapToken: snapToken,
  detail: detail,
);

class _Repo implements RiwayatPesananRepository {
  Hasil<List<Pesanan>> hasil = const Sukses([]);

  /// Bila diisi, dipakai berurutan (elemen terakhir diulang).
  List<Hasil<List<Pesanan>>> antrean = [];
  Map<String, String?> statusTerbaru = {};
  int panggilanDaftar = 0;
  final tambahan = <int>[];
  final gagalProduk = <int>{};

  @override
  Future<Hasil<List<Pesanan>>> daftar() async {
    panggilanDaftar++;
    if (antrean.isNotEmpty) {
      return antrean.length > 1 ? antrean.removeAt(0) : antrean.first;
    }
    return hasil;
  }

  @override
  Future<String?> statusPesananTerbaru(String nomorPesanan) async =>
      statusTerbaru[nomorPesanan];

  @override
  Future<Hasil<void>> tambahKeKeranjang({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    if (gagalProduk.contains(produkId)) return const Gagal('stok habis');
    tambahan.add(produkId);
    return const Sukses<void>(null);
  }
}

RiwayatPesananController _buat(
  _Repo repo, {
  bool login = true,
  void Function()? saatSinkron,
}) => RiwayatPesananController(
  muat: MuatRiwayatPesanan(repo),
  periksa: PeriksaPembayaranTertunda(repo),
  beliLagi: BeliLagi(repo),
  sudahLogin: () => login,
  sinkronkanTas: () async => saatSinkron?.call(),
);

void main() {
  group('KategoriPesanan', () {
    final semua = [
      _pesanan(1, 'menunggu_pembayaran'),
      _pesanan(2, 'DIKIRIM', kurir: 'JNE'),
      _pesanan(3, 'selesai', detail: [_detail(nama: 'Blazer Linen')]),
      _pesanan(4, 'dibatalkan'),
    ];

    test('mengelompokkan per tab (status tak peka huruf besar)', () {
      expect(
        KategoriPesanan.saring(semua, TabPesanan.proses).map((p) => p.id),
        [1, 2],
      );
      expect(
        KategoriPesanan.saring(semua, TabPesanan.selesai).map((p) => p.id),
        [3],
      );
      expect(
        KategoriPesanan.saring(semua, TabPesanan.dibatalkan).map((p) => p.id),
        [4],
      );
    });

    test('pencarian: nomor, kurir, nama produk', () {
      List<int> cari(TabPesanan t, String q) => KategoriPesanan.saring(
        semua,
        t,
        kataKunci: q,
      ).map((p) => p.id).toList();
      expect(cari(TabPesanan.proses, 'me-1'), [1]);
      expect(cari(TabPesanan.proses, ' jne '), [2]);
      expect(cari(TabPesanan.selesai, 'blazer'), [3]);
      expect(cari(TabPesanan.selesai, 'tidak ada'), isEmpty);
    });

    test('samaStatus mendeteksi perubahan status dan jumlah', () {
      final a = [_pesanan(1, 'dibayar'), _pesanan(2, 'selesai')];
      expect(
        KategoriPesanan.samaStatus(a, [
          _pesanan(2, 'selesai'),
          _pesanan(1, 'dibayar'),
        ]),
        isTrue,
      );
      expect(
        KategoriPesanan.samaStatus(a, [
          _pesanan(1, 'diproses'),
          _pesanan(2, 'selesai'),
        ]),
        isFalse,
      );
      expect(KategoriPesanan.samaStatus(a, [_pesanan(1, 'dibayar')]), isFalse);
    });
  });

  group('RiwayatPesananController', () {
    test('belum login → kosong tanpa memanggil API', () async {
      final repo = _Repo();
      final c = _buat(repo, login: false);
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.kosong);
      expect(repo.panggilanDaftar, 0);
    });

    test('muat berhasil mengisi daftar dan hitungan tab', () async {
      final repo = _Repo()
        ..hasil = Sukses([_pesanan(1, 'diproses'), _pesanan(2, 'selesai')]);
      final c = _buat(repo);
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.jumlahTab(TabPesanan.proses), 1);
      expect(c.jumlahTab(TabPesanan.selesai), 1);
      expect(c.tampil.single.id, 1);
    });

    test('muat gagal → galat dengan pesan', () async {
      final repo = _Repo()..hasil = const Gagal('Tidak ada koneksi');
      final c = _buat(repo);
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'Tidak ada koneksi');
    });

    test(
      'pesanan menunggu bayar yang sudah berubah memicu muat ulang',
      () async {
        final repo = _Repo()
          ..antrean = [
            Sukses([_pesanan(1, 'menunggu_pembayaran', snapToken: 't')]),
            Sukses([_pesanan(1, 'dibayar')]),
          ]
          ..statusTerbaru = {'ME-1': 'dibayar'};
        final c = _buat(repo);

        await c.mulai();

        expect(repo.panggilanDaftar, 2);
        expect(c.semua.single.status, 'dibayar');
      },
    );

    test('muatSenyap hanya memperbarui bila status berubah', () async {
      final repo = _Repo()..hasil = Sukses([_pesanan(1, 'diproses')]);
      final c = _buat(repo);
      await c.mulai();

      var notif = 0;
      c.addListener(() => notif++);

      await c.muatSenyap();
      expect(notif, 0);

      repo.hasil = Sukses([_pesanan(1, 'dikirim')]);
      await c.muatSenyap();
      expect(notif, 1);
      expect(c.semua.single.status, 'dikirim');
    });

    test('muatSenyap diabaikan bila belum berhasil dimuat', () async {
      final repo = _Repo();
      final c = _buat(repo, login: false);
      await c.mulai();
      await c.muatSenyap();
      expect(repo.panggilanDaftar, 0);
    });

    test('logout mengosongkan daftar', () async {
      var login = true;
      final repo = _Repo()..hasil = Sukses([_pesanan(1, 'diproses')]);
      final c = RiwayatPesananController(
        muat: MuatRiwayatPesanan(repo),
        periksa: PeriksaPembayaranTertunda(repo),
        beliLagi: BeliLagi(repo),
        sudahLogin: () => login,
        sinkronkanTas: () async {},
      );
      await c.mulai();
      login = false;
      await c.saatAuthBerubah();
      expect(c.semua, isEmpty);
      expect(c.keadaan, KeadaanMuat.kosong);
    });

    test('tab, pencarian, dan setel ulang', () async {
      final repo = _Repo()
        ..hasil = Sukses([_pesanan(1, 'diproses'), _pesanan(2, 'selesai')]);
      final c = _buat(repo);
      await c.mulai();

      c.pilihTab(TabPesanan.selesai);
      expect(c.tampil.single.id, 2);

      c.alihkanCari();
      c.ubahKataKunci('xyz');
      expect(c.tampil, isEmpty);

      c.alihkanCari(); // tutup → kata kunci dibersihkan
      expect(c.kataKunci, '');
      expect(c.tampil.single.id, 2);

      c.setelUlang();
      expect(c.tab, TabPesanan.proses);
      expect(c.modeCari, isFalse);
    });

    test('beliLagi: menghitung yang berhasil dan menyinkronkan tas', () async {
      final repo = _Repo()..gagalProduk.add(9);
      var sinkron = 0;
      final c = _buat(repo, saatSinkron: () => sinkron++);
      final p = _pesanan(
        1,
        'selesai',
        detail: [
          _detail(produkId: 1),
          _detail(produkId: 9),
          _detail(produkId: null),
          _detail(produkId: 3, jumlah: 0),
        ],
      );

      final hasil = await c.beliLagi(p);

      expect((hasil as Sukses<int>).data, 2);
      expect(repo.tambahan, [1, 3]);
      expect(sinkron, 1);
    });

    test('beliLagi tanpa detail → Gagal', () async {
      final c = _buat(_Repo());
      final hasil = await c.beliLagi(_pesanan(1, 'selesai'));
      expect(hasil, isA<Gagal<int>>());
    });

    test('dispose saat memuat tidak melempar', () async {
      final repo = _Repo()..hasil = Sukses([_pesanan(1, 'diproses')]);
      final c = _buat(repo);
      final f = c.mulai();
      c.dispose();
      await f;
    });
  });
}
