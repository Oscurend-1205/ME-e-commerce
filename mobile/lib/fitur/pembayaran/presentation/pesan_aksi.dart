/// Jenis pesan singkat (toast) yang diminta controller untuk ditampilkan UI.
enum JenisPesanAksi { menunggu, galat, sukses, info }

/// Pesan hasil sebuah aksi; UI yang memutuskan ikon/warna toast.
class PesanAksi {
  final String pesan;
  final JenisPesanAksi jenis;
  const PesanAksi(this.pesan, this.jenis);
}
