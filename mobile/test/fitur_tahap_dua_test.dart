import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:fashion_store/fitur/auth/presentation/halaman_lupa_password.dart';

Map<String, dynamic> _jsonPesanan({String? resi, String? urlLacak}) => {
  'id': 7,
  'nomor_pesanan': 'ORD-UJI-7',
  'status': 'dikirim',
  'subtotal': 100000,
  'ongkir': 10000,
  'total': 110000,
  'nama_penerima': 'Penerima Uji',
  'alamat': 'Jalan Uji 1',
  'nomor_resi': resi,
  'url_lacak': urlLacak,
  'dikirim_pada': resi == null ? null : '2026-12-02 10:00:00',
};

void main() {
  group('Pesanan.fromJson — lacak resi', () {
    test('membaca nomor resi dan tautan lacak', () {
      final p = Pesanan.fromJson(
        _jsonPesanan(
          resi: 'JNE0012345678',
          urlLacak: 'https://cekresi.com/?noresi=JNE0012345678',
        ),
      );

      expect(p.nomorResi, 'JNE0012345678');
      expect(p.urlLacak, 'https://cekresi.com/?noresi=JNE0012345678');
      expect(p.dikirimPada, '2026-12-02 10:00:00');
    });

    test('pesanan tanpa resi bernilai null', () {
      final p = Pesanan.fromJson(_jsonPesanan());

      expect(p.nomorResi, isNull);
      expect(p.urlLacak, isNull);
    });
  });

  group('HalamanLupaPassword', () {
    testWidgets('menolak email kosong dan format salah tanpa memanggil API', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: HalamanLupaPassword()));

      await tester.tap(find.text('KIRIM KODE'));
      await tester.pump();
      expect(find.text('Email wajib diisi.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('input_email_lupa')),
        'bukan-email',
      );
      await tester.tap(find.text('KIRIM KODE'));
      await tester.pump();
      expect(find.text('Format email tidak valid.'), findsOneWidget);

      // Masih di langkah 1 (form kode belum tampil)
      expect(find.byKey(const Key('input_kode_reset')), findsNothing);
    });

    testWidgets('mengisi email awal dari halaman login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HalamanLupaPassword(emailAwal: 'pembeli@contoh.id'),
        ),
      );

      expect(find.text('pembeli@contoh.id'), findsOneWidget);
    });
  });
}
