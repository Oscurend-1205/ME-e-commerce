import '../../../../core/hasil.dart';
import '../aturan_rincian_pesanan.dart';
import '../rincian_pesanan_repository.dart';

class AlihkanPesananKeCod {
  final RincianPesananRepository _repo;
  const AlihkanPesananKeCod(this._repo);

  Future<Hasil<Map<String, dynamic>?>> call(int id, {String? alasan}) {
    final a = (alasan == null || alasan.isEmpty)
        ? AturanRincianPesanan.alasanBawaan
        : alasan;
    return _repo.alihkanKeCod(id, alasan: a);
  }
}
