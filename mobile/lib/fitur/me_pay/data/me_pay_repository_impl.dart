import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../services/layanan_api.dart';
import '../domain/dompet_me_pay.dart';
import '../domain/me_pay_repository.dart';
import '../domain/transaksi_me_pay.dart';

/// Implementasi memakai [LayananApi] (tanpa cache & tanpa antrean offline:
/// saldo harus selalu data terbaru dari server).
class MePayRepositoryImpl implements MePayRepository {
  const MePayRepositoryImpl();

  Gagal<T> _gagal<T>(ApiResponse r) =>
      Gagal<T>(r.message, kode: r.code, errors: r.errors);

  @override
  Future<Hasil<DompetMePay>> dompet() async {
    final r = await LayananApi.ambilMePay();
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(DompetMePay.fromJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<RiwayatMePay>> riwayat({int halaman = 1}) async {
    final r = await LayananApi.ambilRiwayatMePay(halaman: halaman);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(RiwayatMePay.fromJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<TransaksiMePay>> buatTopUp({
    required int nominal,
    required String metode,
    String? bank,
  }) async {
    final r = await LayananApi.buatTopUpMePay(
      nominal: nominal,
      metode: metode,
      bank: bank,
    );
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(TransaksiMePay.fromJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<TransaksiMePay>> cekTopUp(String referensi) async {
    final r = await LayananApi.cekTopUpMePay(referensi);
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(TransaksiMePay.fromJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }
}
