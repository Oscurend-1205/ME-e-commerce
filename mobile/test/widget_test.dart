import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fashion_store/main.dart';
import 'package:fashion_store/fitur/metode_pembayaran/presentation/halaman_metode_pembayaran.dart';
import 'package:fashion_store/fitur/alamat/presentation/halaman_tambah_alamat.dart';

void main() {
  testWidgets('Aplikasi ME smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AplikasiME());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('BERANDA'), findsAtLeastNWidgets(1));
    expect(find.text('JELAJAH'), findsOneWidget);
    expect(find.text('PESANAN'), findsOneWidget);
    expect(find.text('AKUN'), findsOneWidget);
  });

  testWidgets('Halaman metode pembayaran menolak akses data saat belum login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HalamanMetodePembayaran()));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('Metode pembayaran'), findsOneWidget);
    expect(find.text('Masuk sekarang'), findsOneWidget);
  });

  testWidgets('Halaman tambah alamat baru menampilkan form alamat', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HalamanTambahAlamat()));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('Tambah alamat'), findsOneWidget);
    expect(
      find.textContaining('Nama lengkap penerima', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining('Simpan alamat', skipOffstage: false),
      findsOneWidget,
    );
  });
}
