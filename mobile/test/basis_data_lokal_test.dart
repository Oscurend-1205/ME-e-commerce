import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:fashion_store/services/basis_data_lokal.dart';
import 'package:fashion_store/services/layanan_api.dart';
import 'package:fashion_store/services/pengendali_tampilan.dart';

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

  test(
    'simpan ulang menimpa data lama, kunci tak dikenal bernilai null',
    () async {
      await BasisDataLokal.simpan('k', {'v': 1});
      await BasisDataLokal.simpan('k', {'v': 2});
      expect(await BasisDataLokal.baca('k'), {'v': 2});
      expect(await BasisDataLokal.baca('tidak-ada'), isNull);
    },
  );

  test('hapusDenganAwalan hanya menghapus data pribadi', () async {
    await BasisDataLokal.simpan('pribadi:7:keranjang', {'items': []});
    await BasisDataLokal.simpan('publik:hero-banners', []);
    await BasisDataLokal.hapusDenganAwalan('pribadi:');
    expect(await BasisDataLokal.baca('pribadi:7:keranjang'), isNull);
    expect(await BasisDataLokal.baca('publik:hero-banners'), isNotNull);
  });

  test(
    'antrean sinkronisasi offline menyimpan, membaca FIFO, dan menghapus',
    () async {
      await BasisDataLokal.kosongkanAntrean();
      expect(BasisDataLokal.jumlahAntreanNotifier.value, 0);

      final id1 = await BasisDataLokal.tambahAntrean(
        metode: 'POST',
        url: 'http://127.0.0.1:8000/api/keranjang',
        body: {'produk_id': 1, 'varian_id': 2, 'jumlah': 1},
      );
      final id2 = await BasisDataLokal.tambahAntrean(
        metode: 'DELETE',
        url: 'http://127.0.0.1:8000/api/keranjang/5',
      );

      expect(id1, isNotNull);
      expect(id2, isNotNull);
      expect(BasisDataLokal.jumlahAntreanNotifier.value, 2);

      final antrean = await BasisDataLokal.ambilAntrean();
      expect(antrean.length, 2);
      expect(antrean.first['metode'], 'POST');
      expect(antrean.last['metode'], 'DELETE');

      await BasisDataLokal.hapusAntrean(id1!);
      expect(BasisDataLokal.jumlahAntreanNotifier.value, 1);

      await BasisDataLokal.kosongkanAntrean();
      expect(BasisDataLokal.jumlahAntreanNotifier.value, 0);
    },
  );

  test('LayananApi memakai Dio dengan interceptor terpasang', () {
    expect(LayananApi.dio.options.connectTimeout, isNotNull);
    expect(LayananApi.dio.interceptors, isNotEmpty);
  });

  test(
    'PengendaliTampilan memicu listener tanpa setState dan aman setelah dispose',
    () {
      final pengendali = PengendaliTampilan();
      var terpanggil = 0;
      pengendali.addListener(() => terpanggil++);

      pengendali.perbarui();
      expect(terpanggil, 1);

      pengendali.dispose();
      pengendali.perbarui();
      expect(terpanggil, 1);
    },
  );
}
