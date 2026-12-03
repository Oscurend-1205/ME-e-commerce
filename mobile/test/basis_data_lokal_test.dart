import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:fashion_store/services/basis_data_lokal.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('data tersimpan di SQLite dan terbaca kembali', () async {
    await BasisDataLokal.simpan('publik:produk:|', [
      {'id': 1, 'nama': 'Kemeja Linen'},
    ]);
    final hasil = await BasisDataLokal.baca('publik:produk:|');
    expect(hasil, [
      {'id': 1, 'nama': 'Kemeja Linen'},
    ]);
  });

  test('simpan ulang menimpa data lama, kunci tak dikenal bernilai null', () async {
    await BasisDataLokal.simpan('k', {'v': 1});
    await BasisDataLokal.simpan('k', {'v': 2});
    expect(await BasisDataLokal.baca('k'), {'v': 2});
    expect(await BasisDataLokal.baca('tidak-ada'), isNull);
  });

  test('hapusDenganAwalan hanya menghapus data pribadi', () async {
    await BasisDataLokal.simpan('pribadi:7:keranjang', {'items': []});
    await BasisDataLokal.simpan('publik:hero-banners', []);
    await BasisDataLokal.hapusDenganAwalan('pribadi:');
    expect(await BasisDataLokal.baca('pribadi:7:keranjang'), isNull);
    expect(await BasisDataLokal.baca('publik:hero-banners'), isNotNull);
  });
}
