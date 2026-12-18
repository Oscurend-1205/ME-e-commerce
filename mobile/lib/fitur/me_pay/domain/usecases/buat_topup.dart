import '../../../../core/hasil.dart';
import '../aturan_me_pay.dart';
import '../dompet_me_pay.dart';
import '../me_pay_repository.dart';
import '../transaksi_me_pay.dart';

/// Validasi nominal di sisi klien (respons cepat), lalu buat tagihan di server
/// (server tetap memvalidasi ulang — sumber kebenaran).
class BuatTopUp {
  final MePayRepository _repo;
  const BuatTopUp(this._repo);

  Future<Hasil<TransaksiMePay>> call({
    required DompetMePay dompet,
    required int? nominal,
    required String metode,
    String? bank,
  }) async {
    final galat = AturanMePay.validasiNominal(nominal, dompet);
    if (galat != null) return Gagal(galat, kode: '422');
    if (metode == 'va' && (bank == null || bank.isEmpty)) {
      return const Gagal('Pilih bank Virtual Account.', kode: '422');
    }

    final hasil = await _repo.buatTopUp(
      nominal: nominal!,
      metode: metode,
      bank: metode == 'va' ? bank : null,
    );
    if (hasil case Gagal(:final pesan, :final kode, :final errors)) {
      return Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal membuat tagihan top up.',
        kode: kode,
        errors: errors,
      );
    }
    return hasil;
  }
}
