/// Hasil operasi lapisan data/domain: sukses membawa data, gagal membawa pesan.
sealed class Hasil<T> {
  const Hasil();
}

class Sukses<T> extends Hasil<T> {
  final T data;

  /// true bila perubahan baru tersimpan lokal dan menunggu koneksi kembali.
  final bool tertunda;

  const Sukses(this.data, {this.tertunda = false});

  /// Tambahkan catatan "tertunda" ke [pesan] bila operasi ini tertunda.
  String denganCatatanTertunda(String pesan) =>
      tertunda ? '$pesan Tertunda, menunggu kembali online.' : pesan;
}

class Gagal<T> extends Hasil<T> {
  final String pesan;

  /// Kode galat dari server (mis. `422`, `NO_CONNECTION`), bila ada.
  final String kode;

  /// Galat validasi per kolom dari server, bila ada.
  final Map<String, dynamic>? errors;

  const Gagal(this.pesan, {this.kode = '', this.errors});
}
