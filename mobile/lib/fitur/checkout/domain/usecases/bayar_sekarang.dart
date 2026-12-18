import '../../../../core/hasil.dart';
import '../aturan_pembayaran.dart';
import '../checkout_repository.dart';
import '../lanjutan_pembayaran.dart';
import '../permintaan_checkout.dart';
import '../pesanan_dibuat.dart';

/// Buat pesanan lalu tentukan langkah pembayaran berikutnya.
class BayarSekarang {
  final CheckoutRepository _repo;
  const BayarSekarang(this._repo);

  Future<Hasil<LanjutanPembayaran>> call(PermintaanCheckout permintaan) async {
    final hasil = await _repo.buatPesanan(permintaan);
    switch (hasil) {
      case Gagal(:final pesan, :final kode, :final errors):
        return Gagal(pesan, kode: kode, errors: errors);
      case Sukses(:final data):
        return Sukses(
          tentukanLanjutan(
            permintaan.metode.kode,
            PesananDibuat.fromJson(data),
          ),
        );
    }
  }

  /// Aturan: COD → konfirmasi; ME Pay → lunas; Midtrans tanpa token/ada galat → fallback COD;
  /// Midtrans dengan token → halaman pembayaran; selain itu tidak dikenali.
  static LanjutanPembayaran tentukanLanjutan(
    String kodeMetode,
    PesananDibuat p,
  ) {
    if (AturanPembayaran.kodeCod(kodeMetode)) return KonfirmasiCod(p);

    if (kodeMetode == 'me_pay') return PembayaranMePayLunas(p);

    if (kodeMetode == 'midtrans') {
      if (p.errorMidtrans != null || !p.punyaSnapToken) {
        return FallbackMidtrans(
          p,
          p.errorMidtrans ?? 'Gateway Midtrans sedang tidak dapat dihubungi.',
        );
      }
      return BukaPembayaran(p);
    }
    return PembayaranTidakDikenali(p);
  }
}
