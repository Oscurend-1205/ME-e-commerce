import '../../../models/alamat.dart';

/// Aturan murni buku alamat & form alamat (tanpa Flutter).
class AturanAlamat {
  AturanAlamat._();

  static const filterBuku = ['Semua', 'Utama', 'Rumah', 'Apartemen', 'Kantor'];
  static const labelForm = ['Rumah', 'Apartemen', 'Kantor', 'Lainnya'];

  /// Penyaring daftar buku alamat: 'Semua' | 'Utama' | nama label.
  static List<Alamat> saring(List<Alamat> daftar, String filter) {
    switch (filter) {
      case 'Utama':
        return daftar.where((a) => a.utama).toList();
      case 'Rumah':
      case 'Apartemen':
      case 'Kantor':
        return daftar.where((a) => a.label == filter).toList();
      default:
        return daftar;
    }
  }

  /// Pesan bila alamat tidak boleh dihapus, null bila boleh.
  static String? penghalangHapus(Alamat alamat, int jumlahAlamat) {
    if (alamat.utama && jumlahAlamat > 1) {
      return 'Jadikan alamat lain sebagai utama sebelum menghapus alamat ini.';
    }
    return null;
  }

  /// "+62 812..." / "62812..." / "0812..." → "812..." (prefix +62 sudah tampil di form).
  static String tanpaKodeNegara(String telepon) {
    var t = telepon.trim();
    if (t.startsWith('+62')) {
      t = t.substring(3);
    } else if (t.startsWith('62')) {
      t = t.substring(2);
    } else if (t.startsWith('0')) {
      t = t.substring(1);
    }
    return t.trim();
  }

  static String teleponLengkap(String isianForm) =>
      '+62 ${tanpaKodeNegara(isianForm)}';

  /// Saat mengubah alamat lama, teks kota bisa sudah termasuk di kolom alamat.
  static String alamatLengkap(String jalan, String labelKota) {
    final j = jalan.trim();
    final k = labelKota.trim();
    return (k.isEmpty || j.contains(k)) ? j : '$j, $k';
  }

  /// Label bawaan alamat baru: alamat pertama "Rumah", selanjutnya "Lainnya".
  static String labelBawaan(int jumlahAlamat) =>
      jumlahAlamat == 0 ? 'Rumah' : 'Lainnya';

  /// Alamat pertama selalu menjadi alamat utama.
  static bool utamaBawaan(int jumlahAlamat) => jumlahAlamat == 0;

  /// Teks kolom kota/kecamatan untuk alamat yang sudah ada.
  static String labelKota(Alamat a) {
    final nama = a.kotaNama;
    if (nama == null || nama.isEmpty) return '';
    final kodePos = a.kodePos;
    return [
      nama,
      if (kodePos != null && kodePos.isNotEmpty) kodePos,
    ].join(' - ');
  }

  static const pesanKotaWajib =
      'Pilih kota/kecamatan tujuan terlebih dahulu agar ongkir dapat dihitung.';
}
