import '../../../core/hasil.dart';
import '../../../models/lookbook.dart';
import '../../../services/layanan_api.dart';
import '../domain/lookbook_repository.dart';

/// Implementasi memakai [LayananApi] (Dio + cache offline + cache foto).
class LookbookRepositoryImpl implements LookbookRepository {
  const LookbookRepositoryImpl();

  @override
  Future<Hasil<List<LookbookItem>>> ambil() async {
    final respon = await LayananApi.ambilLookbook();
    if (respon.berhasil && respon.data is List) {
      return Sukses(
        (respon.data as List)
            .whereType<Map>()
            .map((e) => LookbookItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    }
    return Gagal(respon.message);
  }
}
