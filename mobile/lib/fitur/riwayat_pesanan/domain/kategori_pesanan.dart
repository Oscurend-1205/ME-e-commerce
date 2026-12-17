import '../../../models/pesanan.dart';

/// Tab pada halaman riwayat.
enum TabPesanan { proses, selesai, dibatalkan }

/// Aturan murni pengelompokan & pencarian pesanan (tanpa Flutter).
class KategoriPesanan {
  const KategoriPesanan._();

  static const _statusProses = {
    'menunggu_verifikasi',
    'menunggu_pembayaran',
    'menunggu_konfirmasi',
    'dibayar',
    'diproses',
    'dikirim',
  };

  static bool cocok(Pesanan p, TabPesanan tab) {
    final s = p.status.toLowerCase();
    return switch (tab) {
      TabPesanan.proses => _statusProses.contains(s),
      TabPesanan.selesai => s == 'selesai',
      TabPesanan.dibatalkan => s == 'dibatalkan',
    };
  }

  static List<Pesanan> saring(
    List<Pesanan> semua,
    TabPesanan tab, {
    String kataKunci = '',
  }) {
    var hasil = semua.where((p) => cocok(p, tab)).toList();
    final q = kataKunci.toLowerCase().trim();
    if (q.isNotEmpty) {
      hasil = hasil.where((p) {
        return p.nomorPesanan.toLowerCase().contains(q) ||
            (p.namaKurir ?? '').toLowerCase().contains(q) ||
            (p.detail?.any((d) => d.namaProduk.toLowerCase().contains(q)) ??
                false);
      }).toList();
    }
    return hasil;
  }

  /// True bila pasangan (id → status) kedua daftar sama persis.
  static bool samaStatus(List<Pesanan> a, List<Pesanan> b) {
    if (a.length != b.length) return false;
    final lama = {for (final p in a) p.id: p.status};
    return b.every((p) => lama[p.id] == p.status);
  }
}
