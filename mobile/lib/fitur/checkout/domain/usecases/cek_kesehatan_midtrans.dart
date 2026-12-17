import '../../../../core/hasil.dart';
import '../checkout_repository.dart';

/// Gangguan gateway Midtrans beserta pesan dari server (bila ada).
class GangguanMidtrans {
  final String? pesan;
  const GangguanMidtrans(this.pesan);
}

class CekKesehatanMidtrans {
  final CheckoutRepository _repo;
  const CekKesehatanMidtrans(this._repo);

  /// null = gateway normal (atau status tidak diketahui; tidak menghalangi checkout).
  Future<GangguanMidtrans?> call() async {
    try {
      final hasil = await _repo.statusMidtrans();
      if (hasil case Sukses(:final data) when data != null) {
        if (data['tersedia'] != true) {
          return GangguanMidtrans(data['pesan'] as String?);
        }
      }
    } catch (_) {}
    return null;
  }
}
