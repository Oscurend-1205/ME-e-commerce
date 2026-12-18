import '../../../models/alamat.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';

/// Semua masukan yang dibutuhkan untuk membuat pesanan.
class PermintaanCheckout {
  final Alamat alamat;
  final Kurir? kurir;
  final MetodePembayaran metode;
  final List<int> itemKeranjangIds;
  final bool kemasHadiah;
  final String kartuUcapan;

  /// Kode promo yang dipakai (divalidasi ulang oleh server).
  final String? kodePromo;

  /// Kunci unik per percobaan agar klik ganda tidak membuat pesanan ganda.
  final String kunciIdempoten;

  const PermintaanCheckout({
    required this.alamat,
    required this.kurir,
    required this.metode,
    required this.itemKeranjangIds,
    required this.kunciIdempoten,
    this.kemasHadiah = false,
    this.kartuUcapan = '',
    this.kodePromo,
  });

  /// Catatan gabungan: catatan alamat, kemas hadiah, dan kartu ucapan.
  String get catatan => [
    if (alamat.catatan.isNotEmpty) 'Catatan alamat: ${alamat.catatan}',
    if (kemasHadiah) 'Kemas sebagai hadiah',
    if (kartuUcapan.isNotEmpty) 'Kartu ucapan: $kartuUcapan',
  ].join('\n');

  /// Tarif RajaOngkir dikirim agar server memverifikasinya ulang.
  int? get ongkirRajaOngkir =>
      (kurir != null && kurir!.isRajaOngkir) ? kurir!.tarif : null;

  String? get kurirLayanan {
    final k = kurir;
    if (k == null || !k.isRajaOngkir) return null;
    return '${k.nama}${k.wilayah.isNotEmpty ? ' (${k.wilayah})' : ''}';
  }
}
