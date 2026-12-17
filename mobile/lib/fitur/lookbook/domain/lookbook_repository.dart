import '../../../core/hasil.dart';
import '../../../models/lookbook.dart';

/// Kontrak sumber data lookbook. Domain hanya bergantung pada ini.
abstract class LookbookRepository {
  /// Semua edisi lookbook (belum diurutkan).
  Future<Hasil<List<LookbookItem>>> ambil();
}
