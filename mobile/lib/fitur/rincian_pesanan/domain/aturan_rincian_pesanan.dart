import '../../../models/pesanan.dart';
import '../../checkout/domain/aturan_pembayaran.dart';

/// Aturan murni layar rincian pesanan (tanpa Flutter).
class AturanRincianPesanan {
  AturanRincianPesanan._();

  static const alasanLain = 'Alasan lainnya (tulis di bawah)';

  static const daftarAlasanCod = [
    'Saldo e-wallet / rekening tidak mencukupi',
    'Midtrans mengalami gangguan teknis',
    'Lebih nyaman membayar saat barang tiba',
    'Tidak memiliki metode pembayaran online',
    alasanLain,
  ];

  static const alasanBawaan = 'Pengguna memilih COD dari rincian pesanan';

  static bool codMelebihiBatas(int total) => total > AturanPembayaran.batasCod;

  /// Alasan yang dikirim: bila memilih "lainnya" dan teks diisi, pakai teks itu.
  static String alasanAkhir(String? terpilih, String teksBebas) {
    if (terpilih == null) return alasanBawaan;
    final lain = terpilih.contains('lainnya');
    return lain && teksBebas.isNotEmpty ? teksBebas : terpilih;
  }

  /// Apakah hasil polling latar berbeda bermakna dari yang ditampilkan.
  static bool adaPerubahan(Pesanan? lama, Pesanan baru) {
    if (lama == null) return true;
    return lama.status != baru.status ||
        lama.nomorResi != baru.nomorResi ||
        lama.indeksPemberhentian != baru.indeksPemberhentian;
  }
}
