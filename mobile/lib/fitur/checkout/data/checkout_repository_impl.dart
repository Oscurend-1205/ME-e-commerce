import '../../../core/hasil.dart';
import '../../../models/api_response.dart';
import '../../../models/estimasi_checkout.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import '../../../services/layanan_api.dart';
import '../domain/aturan_biaya.dart';
import '../domain/asal_pengiriman.dart';
import '../domain/checkout_repository.dart';
import '../domain/opsi_ongkir.dart';
import '../domain/permintaan_checkout.dart';
import '../domain/promo_dipakai.dart';

/// Implementasi memakai [LayananApi] (Dio, cache SQLite, antrean offline).
class CheckoutRepositoryImpl implements CheckoutRepository {
  const CheckoutRepositoryImpl();

  Gagal<T> _gagal<T>(ApiResponse r) =>
      Gagal<T>(r.message, kode: r.code, errors: r.errors);

  @override
  Future<Hasil<DataKeranjang>> keranjang() async {
    final r = await LayananApi.ambilKeranjang();
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(DataKeranjang.fromJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<List<Kurir>>> kurir() async {
    final r = await LayananApi.ambilKurir();
    if (!r.berhasil) return _gagal(r);
    return Sukses(
      (r.data as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Kurir.fromJson)
          .toList(),
    );
  }

  @override
  Future<Hasil<List<MetodePembayaran>>> metodePembayaran() async {
    final r = await LayananApi.ambilMetodePembayaran();
    if (!r.berhasil) return _gagal(r);
    return Sukses(
      (r.data as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MetodePembayaran.fromJson)
          .toList(),
    );
  }

  @override
  Future<AsalPengiriman?> asalPengiriman() async {
    final r = await LayananApi.ambilPengaturanToko();
    if (!r.berhasil || r.data is! Map) return null;
    final asal = AsalPengiriman.dariJson(r.data as Map);
    return asal.kosong ? null : asal;
  }

  @override
  Future<int> biayaPenanganan() async {
    final r = await LayananApi.ambilPengaturanToko();
    final data = r.berhasil && r.data is Map ? r.data as Map : const {};
    return AturanBiaya.penangananDariPengaturan(data['biaya_penanganan']);
  }

  @override
  Future<Hasil<OpsiOngkir>> opsiOngkir({
    required String kotaId,
    required int beratGram,
    required String namaTujuan,
    double? latitude,
    double? longitude,
    required int fallbackKurirId,
  }) async {
    final r = await LayananApi.cekOngkir(
      destination: kotaId,
      weight: beratGram,
      namaTujuan: namaTujuan,
      latitudeTujuan: latitude,
      longitudeTujuan: longitude,
    );
    if (!r.berhasil || r.data is! List || (r.data as List).isEmpty) {
      return _gagal(r);
    }
    final mentah = (r.data as List).whereType<Map<String, dynamic>>().toList();
    return Sukses(
      OpsiOngkir(
        kurir: mentah
            .map(
              (j) => Kurir.dariRajaOngkir(j, fallbackKurirId: fallbackKurirId),
            )
            .toList(),
        estimasiJarak: mentah.any((e) => e['sumber'] == 'estimasi'),
      ),
    );
  }

  @override
  Future<Hasil<EstimasiCheckout>> estimasi({
    required int kurirId,
    required List<int> itemIds,
    int? alamatId,
    int? ongkirRajaOngkir,
    String? kodePromo,
  }) async {
    final r = await LayananApi.estimasiCheckout(
      kurirId: kurirId,
      itemKeranjangIds: itemIds,
      alamatId: alamatId,
      ongkirRajaOngkir: ongkirRajaOngkir,
      kodePromo: kodePromo,
    );
    if (r.berhasil && r.data != null) return Sukses(r.data!);
    return _gagal(r);
  }

  @override
  Future<Hasil<PromoDipakai>> cekPromo({
    required String kode,
    required List<int> itemIds,
  }) async {
    final r = await LayananApi.cekKodePromo(
      kode: kode,
      itemKeranjangIds: itemIds,
    );
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(PromoDipakai.dariJson(r.data as Map<String, dynamic>));
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<Map<String, dynamic>>> buatPesanan(PermintaanCheckout p) async {
    final r = await LayananApi.checkout(
      kunciIdempoten: p.kunciIdempoten,
      nama: p.alamat.nama,
      alamat: p.alamat.alamat,
      // Alamat dari buku alamat: backend memakai data tersimpan (snapshot penerima)
      alamatId: p.alamat.serverId,
      telepon: p.alamat.telepon,
      catatan: p.catatan.isEmpty ? null : p.catatan,
      kurirId: p.kurir?.id ?? 0,
      metodePembayaranId: p.metode.id,
      itemKeranjangIds: p.itemKeranjangIds,
      ongkirRajaOngkir: p.ongkirRajaOngkir,
      kurirLayanan: p.kurirLayanan,
      kodePromo: p.kodePromo,
    );
    if (r.berhasil && r.data is Map<String, dynamic>) {
      return Sukses(r.data as Map<String, dynamic>);
    }
    return _gagal(r);
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> statusMidtrans() async {
    final r = await LayananApi.cekStatusMidtrans();
    if (!r.berhasil) return _gagal(r);
    return Sukses(
      r.data is Map<String, dynamic> ? r.data as Map<String, dynamic> : null,
    );
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int pesananId, {
    required String alasan,
  }) async {
    final r = await LayananApi.fallbackCod(
      pesananId: pesananId,
      alasan: alasan,
    );
    if (!r.berhasil) return _gagal(r);
    return Sukses(
      r.data is Map<String, dynamic> ? r.data as Map<String, dynamic> : null,
    );
  }
}
