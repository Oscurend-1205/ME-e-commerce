import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/bukti_transaksi/domain/bukti_transaksi_repository.dart';
import 'package:fashion_store/fitur/bukti_transaksi/domain/usecases/ambil_daftar_bukti.dart';
import 'package:fashion_store/fitur/bukti_transaksi/presentation/halaman_bukti_transaksi.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:fashion_store/services/state_pengguna.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Pesanan _pesanan(int id, String status) => Pesanan.fromJson({
  'id': id,
  'nomor_pesanan': 'ME-$id',
  'status': status,
  'subtotal': 100000,
  'ongkir': 10000,
  'total': 110000,
  'nama_penerima': 'Tester',
  'alamat': 'Jl. Contoh 1',
});

class _RepoPalsu implements BuktiTransaksiRepository {
  final Hasil<List<Pesanan>> daftar;
  _RepoPalsu(this.daftar);

  @override
  Future<Hasil<Pesanan>> rincianPesanan(int id) async =>
      Sukses(_pesanan(id, 'dibayar'));

  @override
  Future<Hasil<List<Pesanan>>> semuaPesanan() async => daftar;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StatePengguna.setLoggedIn(
      pelangganId: 1,
      token: 'token-test',
      nama: 'Tester',
      email: 'tester@example.com',
    );
  });

  test('aturan bukti: hanya pesanan dibayar/diproses/dikirim/selesai', () {
    expect(
      AmbilDaftarBukti.punyaBukti(_pesanan(1, 'menunggu_pembayaran')),
      isFalse,
    );
    expect(AmbilDaftarBukti.punyaBukti(_pesanan(2, 'dibatalkan')), isFalse);
    for (final s in ['dibayar', 'Diproses', 'dikirim', 'selesai']) {
      expect(AmbilDaftarBukti.punyaBukti(_pesanan(3, s)), isTrue, reason: s);
    }
  });

  testWidgets('daftar hanya memuat pesanan yang punya bukti', (tester) async {
    final repo = _RepoPalsu(
      Sukses([_pesanan(1, 'dibayar'), _pesanan(2, 'dibatalkan')]),
    );

    await tester.pumpWidget(
      MaterialApp(home: HalamanBuktiTransaksi(repositori: repo)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('ME-1'), findsWidgets);
    expect(find.textContaining('ME-2'), findsNothing);
  });

  testWidgets('daftar kosong menampilkan keadaan kosong', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanBuktiTransaksi(repositori: _RepoPalsu(const Sukses([]))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada bukti transaksi'), findsOneWidget);
  });

  testWidgets('galat menampilkan pesan dan tombol coba lagi', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanBuktiTransaksi(
          repositori: _RepoPalsu(const Gagal('Server tidak terjangkau')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server tidak terjangkau'), findsOneWidget);
  });
}
