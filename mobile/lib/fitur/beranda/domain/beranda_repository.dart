import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';

/// Kontrak sumber data Beranda (banner hero, produk baru, favorit, tas).
/// Domain hanya bergantung pada ini.
abstract class BerandaRepository {
  /// Sinyal penyegaran katalog global (berubah saat stok/pesanan berubah).
  Listenable get versiKatalog;

  /// Banner yang sudah ada di memori/cache (kosong bila belum pernah dimuat).
  List<HeroBannerModel> get bannerTersimpan;

  /// Ambil banner dari server; null bila gagal atau kosong.
  Future<List<HeroBannerModel>?> muatBanner();

  /// Produk dari cache katalog (null bila belum pernah dimuat).
  List<Produk>? get produkTersimpan;

  Future<Hasil<List<Produk>>> muatProduk({bool paksa = false});

  ValueListenable<Set<int>> get favorit;
  bool apakahFavorit(int produkId);
  void toggleFavorit(int produkId);

  Future<Hasil<void>> tambahKeTas({
    required int produkId,
    required int varianId,
    required int jumlah,
  });

  /// Sinkronkan jumlah isi tas dari server.
  Future<void> sinkronkanKeranjang();

  /// Ambil teks Markdown "Tentang Kami" dari pengaturan toko server; null bila gagal.
  Future<String?> muatTentangKami();
}
