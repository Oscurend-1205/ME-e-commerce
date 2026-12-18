import '../../../../core/hasil.dart';
import '../../../../models/alamat.dart';
import '../../../../models/estimasi_checkout.dart';
import '../../../../models/kurir.dart';
import '../checkout_repository.dart';

class HitungEstimasiCheckout {
  final CheckoutRepository _repo;
  const HitungEstimasiCheckout(this._repo);

  /// Tarif RajaOngkir dikirim ke server untuk diverifikasi ulang di sisi server.
  Future<Hasil<EstimasiCheckout>> call({
    required Kurir kurir,
    required List<int> itemIds,
    Alamat? alamat,
    String? kodePromo,
  }) {
    return _repo.estimasi(
      kurirId: kurir.id,
      itemIds: itemIds,
      alamatId: alamat?.serverId,
      ongkirRajaOngkir: kurir.isRajaOngkir ? kurir.tarif : null,
      kodePromo: kodePromo,
    );
  }
}
