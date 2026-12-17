import 'package:flutter/foundation.dart';

import '../../../models/produk.dart';

/// Aksi pada kartu produk yang dijalankan halaman (butuh context/Navigator).
class AksiProdukKatalog {
  final ValueChanged<Produk> toggleWishlist;
  final ValueChanged<Produk> tambahKeranjang;
  final ValueChanged<Produk> bukaRincian;

  const AksiProdukKatalog({
    required this.toggleWishlist,
    required this.tambahKeranjang,
    required this.bukaRincian,
  });
}
