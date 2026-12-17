import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/produk.dart';
import '../../../motion/motion_tokens.dart';
import '../../keranjang/domain/usecases/tambah_ke_keranjang.dart';
import '../domain/aturan_rincian_produk.dart';
import '../domain/usecases/muat_rincian_produk.dart';

enum JenisHasilTambah {
  perluLogin,
  belumPilihVarian,
  varianHabis,
  berhasil,
  gagal,
  dibatalkan,
}

/// Hasil aksi "Tambah ke tas" yang diterjemahkan halaman menjadi dialog/toast.
class HasilTambahKeTas {
  final JenisHasilTambah jenis;
  final String pesan;
  const HasilTambahKeTas(this.jenis, [this.pesan = '']);
}

/// Status layar Rincian Produk (tanpa setState, tanpa akses API langsung).
class RincianProdukController extends ChangeNotifier {
  final int produkId;
  final MuatRincianProduk _muat;
  final TambahKeKeranjang _tambah;
  final bool Function() _sudahLogin;
  final VoidCallback _sinkronkanKeranjang;

  RincianProdukController({
    required this.produkId,
    required MuatRincianProduk muat,
    required TambahKeKeranjang tambah,
    required bool Function() sudahLogin,
    required VoidCallback sinkronkanKeranjang,
  }) : _muat = muat,
       _tambah = tambah,
       _sudahLogin = sudahLogin,
       _sinkronkanKeranjang = sinkronkanKeranjang;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  JenisGalat jenisGalat = JenisGalat.tidakDiketahui;
  String pesanGalat = '';

  Produk? produk;
  Varian? varianTerpilih;
  int jumlah = 1;
  bool sedangMenambahkan = false;
  bool berhasilDitambahkan = false;
  int indeksFotoAktif = 0;

  bool _dibuang = false;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  bool get bisaBeli => AturanRincianProduk.bisaBeli(produk, varianTerpilih);

  Future<void> muat() async {
    keadaan = KeadaanMuat.memuat;
    varianTerpilih = null;
    jumlah = 1;
    indeksFotoAktif = 0;
    berhasilDitambahkan = false;
    _kabari();

    final hasil = await _muat(produkId);
    if (_dibuang) return;

    switch (hasil) {
      case Sukses(:final data):
        produk = data;
        keadaan = KeadaanMuat.berhasil;
        // Auto pilih varian pertama yang ada stoknya jika tersedia.
        varianTerpilih = AturanRincianProduk.varianAwal(data);
      case Gagal(:final pesan, :final kode):
        keadaan = kode == '404' ? KeadaanMuat.kosong : KeadaanMuat.galat;
        jenisGalat = tentukanJenisGalat(kode);
        pesanGalat = pesan;
    }
    _kabari();
  }

  void pilihVarian(Varian? varian) {
    varianTerpilih = varian;
    jumlah = 1;
    _kabari();
  }

  void setIndeksFoto(int indeks) {
    indeksFotoAktif = indeks;
    _kabari();
  }

  /// Ubah kuantitas. Mengembalikan pesan penolakan (untuk toast) bila melewati
  /// stok; null bila diterima atau ditolak diam-diam (kurang dari 1).
  String? ubahJumlah(int baru) {
    final tolak = AturanRincianProduk.tolakJumlah(
      baru,
      AturanRincianProduk.stokMaksimal(produk, varianTerpilih),
    );
    if (tolak != null) return tolak.isEmpty ? null : tolak;
    jumlah = baru;
    _kabari();
    return null;
  }

  Future<HasilTambahKeTas> tambahKeKeranjang() async {
    // Gate autentikasi: guest harus login dulu sebelum belanja.
    if (!_sudahLogin()) {
      return const HasilTambahKeTas(JenisHasilTambah.perluLogin);
    }

    switch (AturanRincianProduk.validasiTambah(produk, varianTerpilih)) {
      case ValidasiTambah.belumPilihVarian:
        return const HasilTambahKeTas(JenisHasilTambah.belumPilihVarian);
      case ValidasiTambah.varianHabis:
        return const HasilTambahKeTas(JenisHasilTambah.varianHabis);
      case ValidasiTambah.boleh:
        break;
    }

    final p = produk!;
    final v = varianTerpilih!;
    sedangMenambahkan = true;
    berhasilDitambahkan = false;
    _kabari();

    final hasil = await _tambah(produkId: p.id, varianId: v.id, jumlah: jumlah);
    if (_dibuang) return const HasilTambahKeTas(JenisHasilTambah.dibatalkan);

    switch (hasil) {
      case final Sukses<void> sukses:
        _sinkronkanKeranjang();
        // Momen Celebrate: CTA morph -> centang sejenak, lalu reset.
        sedangMenambahkan = false;
        berhasilDitambahkan = true;
        _kabari();
        Future.delayed(MotionDur.celebrate, () {
          if (_dibuang) return;
          berhasilDitambahkan = false;
          _kabari();
        });
        return HasilTambahKeTas(
          JenisHasilTambah.berhasil,
          sukses.denganCatatanTertunda(
            '${p.nama} (${v.ukuran}, ${v.warna}) masuk ke tas.',
          ),
        );
      case Gagal(:final pesan):
        sedangMenambahkan = false;
        _kabari();
        return HasilTambahKeTas(JenisHasilTambah.gagal, pesan);
    }
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }
}
