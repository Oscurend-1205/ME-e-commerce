import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:fashion_store/services/basis_data_lokal.dart';
import 'package:fashion_store/services/keranjang_offline.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const kunciDetail = 'publik:produk_detail:7';

  setUp(() async {
    await BasisDataLokal.kosongkanAntrean();
    await BasisDataLokal.hapusDenganAwalan('pribadi:');
    await BasisDataLokal.simpan(kunciDetail, {
      'id': 7,
      'nama': 'Kemeja Linen',
      'harga': 250000,
      'kategori': 'Atasan',
      'stok': 10,
      'tersedia': true,
      'bahan': 'Linen',
      'merek': 'ME',
      'gambar': 'produk/7.jpg',
      'varian': [
        {'id': 70, 'ukuran': 'M', 'warna': 'Putih', 'stok': 5},
      ],
    });
  });

  Map<String, dynamic> tasServer() => {
    'items': [
      {
        'id': 1,
        'produk_id': 3,
        'varian_id': 30,
        'nama_produk': 'Celana',
        'ukuran': 'L',
        'warna': 'Hitam',
        'harga_satuan': 100000,
        'jumlah': 1,
        'subtotal_item': 100000,
      },
    ],
    'subtotal': 100000,
  };

  test(
    'item yang ditambah saat offline tampil di tas dengan penanda tertunda',
    () async {
      final id = await KeranjangOffline.catatTambah(
        produkId: 7,
        varianId: 70,
        jumlah: 2,
      );
      expect(id, isNotNull);
      expect((await BasisDataLokal.ambilAntrean()).length, 1);

      final tas = await KeranjangOffline.gabungkan(tasServer());
      final items = tas['items'] as List;
      expect(items.length, 2);

      final tertunda = items.last as Map;
      expect(tertunda['tertunda'], true);
      expect(tertunda['id'], KeranjangOffline.idItem(id!));
      expect(tertunda['id'] < 0, true);
      expect(tertunda['nama_produk'], 'Kemeja Linen');
      expect(tertunda['ukuran'], 'M');
      expect(tertunda['warna'], 'Putih');
      expect(tertunda['subtotal_item'], 500000);
      expect(tas['subtotal'], 600000);
      // Item dari server tidak ditandai tertunda.
      expect((items.first as Map)['tertunda'], isNull);
    },
  );

  test(
    'produk + varian yang sama digabung, bukan dibuat dua baris antrean',
    () async {
      final a = await KeranjangOffline.catatTambah(
        produkId: 7,
        varianId: 70,
        jumlah: 1,
      );
      final b = await KeranjangOffline.catatTambah(
        produkId: 7,
        varianId: 70,
        jumlah: 2,
      );
      expect(b, a);
      final antrean = await BasisDataLokal.ambilAntrean();
      expect(antrean.length, 1);
      expect(antrean.first['body'], contains('"jumlah":3'));

      final tas = await KeranjangOffline.gabungkan({
        'items': [],
        'subtotal': 0,
      });
      expect((tas['items'] as List).length, 1);
      expect(((tas['items'] as List).first as Map)['jumlah'], 3);
    },
  );

  test('ubah jumlah dan hapus item tertunda memperbarui antrean', () async {
    final id = (await KeranjangOffline.catatTambah(
      produkId: 7,
      varianId: 70,
      jumlah: 1,
    ))!;
    final idItem = KeranjangOffline.idItem(id);

    expect(await KeranjangOffline.ubahJumlahTertunda(idItem, 4), true);
    expect(
      (await BasisDataLokal.ambilAntrean()).first['body'],
      contains('"jumlah":4'),
    );

    expect(await KeranjangOffline.hapusTertunda(idItem), true);
    expect(await BasisDataLokal.ambilAntrean(), isEmpty);
    final tas = await KeranjangOffline.gabungkan(tasServer());
    expect((tas['items'] as List).length, 1);
  });

  test('setelah sinkron berhasil item tertunda hilang dari tampilan', () async {
    final id = (await KeranjangOffline.catatTambah(
      produkId: 7,
      varianId: 70,
      jumlah: 1,
    ))!;
    await BasisDataLokal.hapusAntrean(id);
    await KeranjangOffline.selesaiSinkron(id);

    final tas = await KeranjangOffline.gabungkan(tasServer());
    expect((tas['items'] as List).length, 1);
  });

  test(
    'ubah jumlah & hapus item server saat offline tercermin di cache tas',
    () async {
      const kunci = 'pribadi:tamu:keranjang';
      await BasisDataLokal.simpan(kunci, tasServer());

      await KeranjangOffline.terapkanPerubahanServerKeCache(
        metode: 'PUT',
        idItem: 1,
        body: {'jumlah': 3},
      );
      var cache = await BasisDataLokal.baca(kunci) as Map;
      var item = (cache['items'] as List).first as Map;
      expect(item['jumlah'], 3);
      expect(item['subtotal_item'], 300000);
      expect(item['tertunda'], true);
      expect(cache['subtotal'], 300000);

      await KeranjangOffline.terapkanPerubahanServerKeCache(
        metode: 'DELETE',
        idItem: 1,
      );
      cache = await BasisDataLokal.baca(kunci) as Map;
      expect(cache['items'], isEmpty);
      expect(cache['subtotal'], 0);
    },
  );
}
