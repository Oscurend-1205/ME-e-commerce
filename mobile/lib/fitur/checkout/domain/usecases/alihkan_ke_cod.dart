import '../../../../core/hasil.dart';
import '../checkout_repository.dart';

class AlihkanKeCod {
  final CheckoutRepository _repo;
  const AlihkanKeCod(this._repo);

  Future<Hasil<Map<String, dynamic>?>> call(int pesananId) {
    return _repo.alihkanKeCod(
      pesananId,
      alasan: 'Fallback otomatis dari gangguan Midtrans di checkout',
    );
  }
}
