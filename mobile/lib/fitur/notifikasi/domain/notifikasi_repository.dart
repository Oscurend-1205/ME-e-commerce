import '../../../core/hasil.dart';
import '../../../models/chat.dart';

/// Kontrak sumber data pusat notifikasi (permintaan pertemanan).
abstract class NotifikasiRepository {
  /// Permintaan pertemanan masuk. Gagal bila server tidak terjangkau.
  Future<Hasil<List<PermintaanTeman>>> permintaanMasuk();

  /// Sukses/Gagal sama-sama membawa pesan server untuk ditampilkan ke pengguna.
  Future<Hasil<String>> terima(int permintaanId);
  Future<Hasil<String>> tolak(int permintaanId);
}
