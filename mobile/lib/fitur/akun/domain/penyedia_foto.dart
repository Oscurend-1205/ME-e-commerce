enum SumberFoto { kamera, galeri }

enum StatusIzinFoto { diberikan, ditolak, ditolakPermanen }

/// Kontrak akses kamera/galeri (izin + pemilihan berkas). Implementasi di
/// lapisan data membungkus plugin sehingga domain/presentation bisa di-fake.
abstract class PenyediaFoto {
  /// Memeriksa dan, bila perlu, meminta izin untuk [sumber].
  Future<StatusIzinFoto> pastikanIzin(SumberFoto sumber);

  /// Path berkas terpilih, atau null bila pengguna membatalkan.
  Future<String?> pilihFoto(SumberFoto sumber);

  /// Membuka pengaturan aplikasi (untuk izin yang ditolak permanen).
  Future<void> bukaPengaturan();
}
