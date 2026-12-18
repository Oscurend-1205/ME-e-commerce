import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:fashion_store/fitur/retur/presentation/halaman_ajukan_retur.dart';

Map<String, dynamic> _jsonPesanan({
  Map<String, dynamic>? retur,
  bool tersedia = false,
}) => {
  'id': 9,
  'nomor_pesanan': 'ORD-RETUR-9',
  'status': 'selesai',
  'subtotal': 200000,
  'ongkir': 10000,
  'total': 210000,
  'nama_penerima': 'Penerima Uji',
  'alamat': 'Jalan Uji 1',
  'retur': retur,
  'retur_tersedia': tersedia,
  'batas_retur': '2026-12-10 10:00:00',
};

void main() {
  group('Pesanan.fromJson — retur', () {
    test('membaca status retur dari server', () {
      final p = Pesanan.fromJson(
        _jsonPesanan(
          retur: {
            'id': 1,
            'status': 'dana_dikembalikan',
            'status_label': 'Dana dikembalikan',
            'alasan': 'barang_rusak',
            'alasan_label': 'Barang rusak / cacat',
            'keterangan': 'Jahitan lepas di bagian lengan.',
            'nama_bank': 'BCA',
            'nomor_rekening': '••••••7890',
            'nama_pemilik_rekening': 'Pembeli',
            'catatan_admin': 'TRF-001',
            'jumlah_refund': 200000,
          },
        ),
      );

      expect(p.retur, isNotNull);
      expect(p.retur!.statusLabel, 'Dana dikembalikan');
      expect(p.retur!.jumlahRefund, 200000);
      expect(p.retur!.selesai, isTrue);
      expect(p.returTersedia, isFalse);
    });

    test('pesanan tanpa retur menandai ketersediaan retur', () {
      final p = Pesanan.fromJson(_jsonPesanan(tersedia: true));

      expect(p.retur, isNull);
      expect(p.returTersedia, isTrue);
      expect(p.batasRetur, '2026-12-10 10:00:00');
    });
  });

  testWidgets('form retur menolak data kosong tanpa memanggil API', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final pesanan = Pesanan.fromJson(_jsonPesanan(tersedia: true));
    await tester.pumpWidget(
      MaterialApp(home: HalamanAjukanRetur(pesanan: pesanan)),
    );

    await tester.tap(find.byKey(const Key('retur_kirim')));
    await tester.pump();

    expect(find.text('Pilih alasan retur.'), findsOneWidget);
    expect(find.text('Keterangan minimal 10 karakter.'), findsOneWidget);
    expect(find.text('Nama bank wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor rekening harus 6–20 digit.'), findsOneWidget);
    expect(find.text('Nama pemilik rekening wajib diisi.'), findsOneWidget);
  });

  testWidgets('kolom nomor rekening hanya menerima angka', (tester) async {
    final pesanan = Pesanan.fromJson(_jsonPesanan(tersedia: true));
    await tester.pumpWidget(
      MaterialApp(home: HalamanAjukanRetur(pesanan: pesanan)),
    );

    await tester.enterText(
      find.byKey(const Key('retur_rekening')),
      '12ab34-56',
    );
    expect(find.text('123456'), findsOneWidget);
  });
}
