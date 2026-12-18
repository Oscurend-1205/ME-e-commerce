import '../../../core/hasil.dart';
import 'dompet_me_pay.dart';
import 'transaksi_me_pay.dart';

/// Kontrak sumber data ME Pay. Domain hanya bergantung pada ini.
abstract class MePayRepository {
  /// Saldo + batas top up + bank VA.
  Future<Hasil<DompetMePay>> dompet();

  Future<Hasil<RiwayatMePay>> riwayat({int halaman = 1});

  /// [metode]: `qris` atau `va` (wajib [bank] untuk `va`).
  Future<Hasil<TransaksiMePay>> buatTopUp({
    required int nominal,
    required String metode,
    String? bank,
  });

  /// Status terbaru top up (server menyinkronkan ke Midtrans).
  Future<Hasil<TransaksiMePay>> cekTopUp(String referensi);
}
