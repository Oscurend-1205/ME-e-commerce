import 'pesanan_dibuat.dart';

/// Langkah berikutnya setelah pesanan berhasil dibuat.
sealed class LanjutanPembayaran {
  final PesananDibuat pesanan;
  const LanjutanPembayaran(this.pesanan);
}

/// COD: tampilkan konfirmasi pesanan tunai di tempat.
class KonfirmasiCod extends LanjutanPembayaran {
  const KonfirmasiCod(super.pesanan);
}

/// Midtrans bermasalah: tawarkan pengalihan ke COD.
class FallbackMidtrans extends LanjutanPembayaran {
  final String pesanError;
  const FallbackMidtrans(super.pesanan, this.pesanError);
}

/// Midtrans siap: buka halaman pembayaran.
class BukaPembayaran extends LanjutanPembayaran {
  const BukaPembayaran(super.pesanan);
}

/// ME Pay: saldo sudah terpotong dan pesanan langsung lunas — tidak ada langkah bayar lagi.
class PembayaranMePayLunas extends LanjutanPembayaran {
  const PembayaranMePayLunas(super.pesanan);
}

/// Respons tidak cocok dengan metode yang dipilih (salah konfigurasi backend).
class PembayaranTidakDikenali extends LanjutanPembayaran {
  const PembayaranTidakDikenali(super.pesanan);
}
