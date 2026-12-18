import 'package:fashion_store/fitur/riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';
import 'package:fashion_store/services/state_pengguna.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Halaman riwayat pesanan menolak akses saat user belum login', (
    tester,
  ) async {
    StatePengguna.setLoggedOut();

    await tester.pumpWidget(const MaterialApp(home: HalamanRiwayatPesanan()));

    expect(
      find.text(
        'Silakan masuk untuk melihat riwayat pesanan dan status pengiriman Anda.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(RegExp(r'^MASUK$', caseSensitive: false)),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
  });
}
