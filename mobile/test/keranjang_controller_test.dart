import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/keranjang/domain/keranjang_repository.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/hapus_item_keranjang.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/muat_keranjang.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/tambah_ke_keranjang.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/ubah_jumlah_item.dart';
import 'package:fashion_store/fitur/keranjang/domain/usecases/ubah_varian_item.dart';
import 'package:fashion_store/fitur/keranjang/presentation/keranjang_controller.dart';
import 'package:fashion_store/models/keranjang.dart';
import 'package:fashion_store/models/produk.dart';
import 'package:flutter_test/flutter_test.dart';

ItemKeranjang _item(
  int id,
  int produkId, {
  int jumlah = 1,
  bool tertunda = false,
}) => ItemKeranjang(
  id: id,
  produkId: produkId,
  varianId: 1,
  namaProduk: 'P$produkId',
  ukuran: 'M',
  warna: 'Hitam',
  hargaSatuan: 100000,
  jumlah: jumlah,
  subtotalItem: 100000 * jumlah,
  tertunda: tertunda,
);

Produk _produk(int id) => Produk.fromJson({
  'id': id,
  'nama': 'Produk $id',
  'harga': 100000,
  'kategori': 'Baju',
  'tersedia': true,
});

class _RepoPalsu implements KeranjangRepository {
  List<ItemKeranjang> items;
  bool ubahBerhasil = true;
  bool hapusBerhasil = true;
  final dihapus = <int>[];

  _RepoPalsu(this.items);

  @override
  Future<Hasil<DataKeranjang>> ambil() async => Sukses(
    DataKeranjang(
      items: List.of(items),
      subtotal: items.fold(0, (s, i) => s + i.subtotalItem),
    ),
  );

  @override
  Future<Hasil<List<Produk>>> semuaProduk() async =>
      Sukses([for (var i = 1; i <= 9; i++) _produk(i)]);

  @override
  Future<Hasil<Produk>> rincianProduk(int id) async => Sukses(_produk(id));

  @override
  Future<Hasil<void>> tambah({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async => const Sukses<void>(null);

  @override
  Future<Hasil<void>> ubahJumlah(int itemId, int jumlah) async =>
      ubahBerhasil ? const Sukses<void>(null) : const Gagal('Stok tidak cukup');

  @override
  Future<Hasil<void>> ubahVarian(
    int itemId, {
    required int varianId,
    required int jumlah,
  }) async => const Sukses<void>(null);

  @override
  Future<Hasil<void>> hapus(int itemId) async {
    if (!hapusBerhasil) return const Gagal('Gagal menghapus');
    dihapus.add(itemId);
    items = items.where((i) => i.id != itemId).toList();
    return const Sukses<void>(null);
  }
}

KeranjangController _buat(
  _RepoPalsu repo, {
  bool login = true,
  void Function(int)? onJumlah,
  void Function()? onIsi,
}) => KeranjangController(
  muat: MuatKeranjang(repo),
  ubahJumlah: UbahJumlahItem(repo),
  ubahVarian: UbahVarianItem(repo),
  hapus: HapusItemKeranjang(repo),
  tambah: TambahKeKeranjang(repo),
  sudahLogin: () => login,
  onJumlahTas: onJumlah ?? (_) {},
  onIsiBerubah: onIsi ?? () {},
);

void main() {
  test('belum login: keadaan kosong dan jumlah tas 0', () async {
    var jumlah = -1;
    final c = _buat(_RepoPalsu([]), login: false, onJumlah: (j) => jumlah = j);
    await c.muat();
    expect(c.keadaan, KeadaanMuat.kosong);
    expect(jumlah, 0);
  });

  test(
    'muat: semua item dipilih, item tertunda tidak, rekomendasi bukan isi tas',
    () async {
      var total = 0;
      var isiBerubah = 0;
      final repo = _RepoPalsu([
        _item(1, 1, jumlah: 2),
        _item(2, 2),
        _item(3, 3, tertunda: true),
      ]);
      final c = _buat(
        repo,
        onJumlah: (j) => total = j,
        onIsi: () => isiBerubah++,
      );

      await c.muat();

      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.itemTerpilihIds, {1, 2});
      expect(c.subtotal, 300000);
      expect(c.jumlahItem, 3);
      expect(total, 4); // semua barang di tas, termasuk yang tertunda
      expect(isiBerubah, 1);
      expect(c.rekomendasi.map((p) => p.id), isNot(contains(1)));
      expect(c.rekomendasi.length, MuatKeranjang.maksRekomendasi);

      await c.muat(); // isi sama: katalog tidak perlu disegarkan lagi
      expect(isiBerubah, 1);
    },
  );

  test('pilihan: pilih semua dan ubah per item', () async {
    final c = _buat(_RepoPalsu([_item(1, 1), _item(2, 2)]));
    await c.muat();
    expect(c.semuaItemTerpilih, isTrue);

    c.ubahPilihanSemua();
    expect(c.itemTerpilihIds, isEmpty);

    c.ubahPilihanItem(_item(2, 2), true);
    expect(c.itemTerpilihIds, {2});
    expect(c.subtotal, 100000);
  });

  test('ubahJumlah gagal: tampilan dikembalikan', () async {
    final repo = _RepoPalsu([_item(1, 1)])..ubahBerhasil = false;
    final c = _buat(repo);
    await c.muat();

    final hasil = await c.ubahJumlah(c.data!.items.first, 5);

    expect(hasil, isA<Gagal<void>>());
    expect(c.data!.items.first.jumlah, 1);
  });

  test('ubahJumlah berhasil: jumlah berubah', () async {
    final repo = _RepoPalsu([_item(1, 1)]);
    final c = _buat(repo);
    await c.muat();

    final hasil = await c.ubahJumlah(c.data!.items.first, 3);

    expect(hasil, isA<Sukses<void>>());
    expect(c.data!.items.first.jumlah, 3);
    expect(c.subtotal, 300000);
  });

  test('hapus: item hilang dan keluar dari pilihan', () async {
    final repo = _RepoPalsu([_item(1, 1), _item(2, 2)]);
    final c = _buat(repo);
    await c.muat();

    await c.hapus(c.data!.items.first);

    expect(repo.dihapus, [1]);
    expect(c.data!.items.map((i) => i.id), [2]);
    expect(c.itemTerpilihIds, {2});
  });

  test('hapus gagal: item kembali', () async {
    final repo = _RepoPalsu([_item(1, 1)])..hapusBerhasil = false;
    final c = _buat(repo);
    await c.muat();

    final hasil = await c.hapus(c.data!.items.first);

    expect(hasil, isA<Gagal<void>>());
    expect(c.data!.items.length, 1);
  });

  test('kosongkan: semua item dihapus', () async {
    final repo = _RepoPalsu([_item(1, 1), _item(2, 2)]);
    final c = _buat(repo);
    await c.muat();

    await c.kosongkan();

    expect(repo.dihapus, [1, 2]);
    expect(c.sedangMemperbarui, isFalse);
  });

  test('jumlah di bawah 1 ditolak use case', () async {
    final hasil = await UbahJumlahItem(_RepoPalsu([]))(1, 0);
    expect(hasil, isA<Gagal<void>>());
  });
}
