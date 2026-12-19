import '../../../core/hasil.dart';
import '../../../models/estimasi_checkout.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import 'asal_pengiriman.dart';
import 'opsi_ongkir.dart';
import 'permintaan_checkout.dart';
import 'promo_dipakai.dart';

/// Kontrak sumber data seluruh alur checkout (review → pengiriman → bayar).
abstract class CheckoutRepository {
  Future<Hasil<DataKeranjang>> keranjang();
  Future<Hasil<List<Kurir>>> kurir();
  Future<Hasil<List<MetodePembayaran>>> metodePembayaran();

  /// Biaya penanganan per pesanan (pengaturan admin).
  Future<int> biayaPenanganan();

  /// Lokasi toko asal pengiriman (pengaturan admin); null bila tak tersedia.
  Future<AsalPengiriman?> asalPengiriman() async => null;

  /// Tarif kurir ke kota tujuan (real-time RajaOngkir atau estimasi jarak).
  Future<Hasil<OpsiOngkir>> opsiOngkir({
    required String kotaId,
    required int beratGram,
    required String namaTujuan,
    double? latitude,
    double? longitude,
    required int fallbackKurirId,
  });

  /// Ringkasan tagihan yang dihitung server (sumber kebenaran harga).
  Future<Hasil<EstimasiCheckout>> estimasi({
    required int kurirId,
    required List<int> itemIds,
    int? alamatId,
    int? ongkirRajaOngkir,
    String? kodePromo,
  });

  /// Validasi kode promo di server untuk item terpilih.
  Future<Hasil<PromoDipakai>> cekPromo({
    required String kode,
    required List<int> itemIds,
  });

  /// Buat pesanan. Data mentah dipetakan ke `PesananDibuat` oleh use case.
  Future<Hasil<Map<String, dynamic>>> buatPesanan(
    PermintaanCheckout permintaan,
  );

  /// Status gateway Midtrans; data null bila server tidak mengirimnya.
  Future<Hasil<Map<String, dynamic>?>> statusMidtrans();

  /// Alihkan pesanan online yang gagal menjadi COD.
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int pesananId, {
    required String alasan,
  });
}
