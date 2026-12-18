import 'package:fashion_store/fitur/pembayaran/presentation/halaman_konfirmasi_cod.dart';
import 'package:fashion_store/services/state_pengguna.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Halaman konfirmasi COD menampilkan nomor pesanan dan instruksi pembayaran tunai',
    (tester) async {
      StatePengguna.setLoggedIn(
        pelangganId: 1,
        token: 'token-test',
        nama: 'Auril Aditya',
        email: 'auril@toko-me.test',
      );

      final dummyPesanan = {
        'id': 99,
        'nomor_pesanan': 'ORD-COD-TEST-123',
        'status': 'menunggu_verifikasi',
        'subtotal': 350000,
        'ongkir': 15000,
        'total': 365000,
        'nama_penerima': 'Auril Aditya',
        'alamat': 'Jl. Kaliurang KM 5 No. 42, Sleman',
        'nama_kurir': 'JNE Reguler',
        'metode_pembayaran': 'Tunai di Tempat (COD)',
        'is_cod': true,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: HalamanKonfirmasiCod(
            pesananId: 99,
            dataPesananAwal: dummyPesanan,
          ),
        ),
      );

      // Initial pump and settle
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('Pesanan COD'), findsOneWidget);
      expect(find.text('Pesanan COD diterima'), findsOneWidget);
      expect(find.text('Tagihan tunai (COD)'), findsOneWidget);
      expect(
        find.textContaining('Pembayaran saat barang tiba', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.textContaining('Lihat riwayat pesanan', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.textContaining('Kembali ke beranda', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('No. #ORD-COD-TEST-123'), findsOneWidget);
    },
  );
}
