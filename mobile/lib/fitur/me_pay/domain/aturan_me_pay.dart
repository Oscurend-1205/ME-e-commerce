import '../../../widgets/format_rupiah.dart';
import 'dompet_me_pay.dart';
import 'transaksi_me_pay.dart';

/// Aturan bisnis & teks ME Pay yang dipakai bersama oleh beberapa layar.
class AturanMePay {
  AturanMePay._();

  /// Kode metode pembayaran ME Pay di server (`metode_pembayaran.kode`).
  static const String kodeMetode = 'me_pay';

  static const List<int> nominalCepat = [
    25000,
    50000,
    100000,
    250000,
    500000,
    1000000,
  ];

  /// Ambil angka dari teks input (abaikan titik/spasi/"Rp"); null bila kosong.
  static int? parseNominal(String teks) {
    final digit = teks.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.isEmpty) return null;
    return int.tryParse(digit);
  }

  /// Pesan galat untuk nominal top up, atau null bila valid.
  static String? validasiNominal(int? nominal, DompetMePay dompet) {
    if (nominal == null) return 'Masukkan nominal top up.';
    if (nominal < dompet.minTopUp) {
      return 'Minimal top up ${formatRupiah(dompet.minTopUp)}.';
    }
    if (nominal > dompet.maksTopUp) {
      return 'Maksimal top up ${formatRupiah(dompet.maksTopUp)} per transaksi.';
    }
    if (dompet.saldo + nominal > dompet.maksSaldo) {
      return 'Saldo ME Pay maksimal ${formatRupiah(dompet.maksSaldo)}.';
    }
    return null;
  }

  static String labelMetode(String? kode) {
    final k = kode ?? '';
    if (k == 'qris') return 'QRIS';
    if (k == 'me_pay') return 'ME Pay';
    if (k.startsWith('va_')) {
      return 'Virtual Account ${k.substring(3).toUpperCase()}';
    }
    return '-';
  }

  static String judulTransaksi(TransaksiMePay t) {
    switch (t.jenis) {
      case 'topup':
        return 'Top up saldo';
      case 'pembayaran':
        return 'Pembayaran pesanan';
      case 'refund':
        return 'Pengembalian dana';
      case 'penyesuaian':
        return 'Penyesuaian saldo';
      default:
        return 'Transaksi';
    }
  }

  static String labelStatus(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu pembayaran';
      case 'berhasil':
        return 'Berhasil';
      case 'gagal':
        return 'Gagal';
      case 'kedaluwarsa':
        return 'Kedaluwarsa';
      default:
        return status;
    }
  }

  /// Status akhir: tidak akan berubah lagi (polling boleh berhenti).
  static bool statusFinal(String status) =>
      status == 'berhasil' || status == 'gagal';

  /// Nominal bertanda untuk daftar riwayat, mis. "+Rp 50.000" / "-Rp 120.000".
  static String nominalBertanda(TransaksiMePay t) =>
      '${t.masuk ? '+' : '-'}${formatRupiah(t.nominal)}';

  static const _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Mis. "19 Des 2026, 14:05". Manual agar tidak bergantung pada inisialisasi locale.
  static String formatTanggal(DateTime? waktu) {
    if (waktu == null) return '';
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${waktu.day} ${_bulan[waktu.month - 1]} ${waktu.year}, '
        '${dua(waktu.hour)}:${dua(waktu.minute)}';
  }

  /// Format sisa waktu `mm:ss` (atau `jj:mm:ss` bila lebih dari satu jam).
  static String formatWaktu(int detik) {
    final d = detik < 0 ? 0 : detik;
    final j = d ~/ 3600;
    final m = (d % 3600) ~/ 60;
    final s = d % 60;
    String dua(int n) => n.toString().padLeft(2, '0');
    return j > 0 ? '${dua(j)}:${dua(m)}:${dua(s)}' : '${dua(m)}:${dua(s)}';
  }
}
