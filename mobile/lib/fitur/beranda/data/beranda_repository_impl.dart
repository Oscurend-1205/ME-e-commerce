import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/hero_banner.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../../../services/state_katalog.dart';
import '../../../services/state_pengguna.dart';
import '../domain/beranda_repository.dart';

/// Implementasi memakai [StateKatalog] (cache stale-while-revalidate),
/// [LayananApi] (keranjang) dan [StatePengguna] (favorit, versi katalog).
class BerandaRepositoryImpl implements BerandaRepository {
  final StateKatalog _katalog;

  const BerandaRepositoryImpl(this._katalog);

  @override
  Listenable get versiKatalog => StatePengguna.versiKatalogNotifier;

  @override
  List<HeroBannerModel> get bannerTersimpan => _katalog.heroBanner;

  @override
  Future<List<HeroBannerModel>?> muatBanner() => _katalog.muatHeroBanner();

  @override
  List<Produk>? get produkTersimpan => _katalog.produkTersimpan();

  @override
  Future<Hasil<List<Produk>>> muatProduk({bool paksa = false}) async {
    final hasil = await _katalog.muatProduk(paksa: paksa);
    if (hasil.berhasil) return Sukses(hasil.produk!);
    return Gagal(hasil.pesanGalat, kode: hasil.kodeGalat);
  }

  @override
  ValueListenable<Set<int>> get favorit => StatePengguna.wishlistNotifier;

  @override
  bool apakahFavorit(int produkId) => StatePengguna.isWishlist(produkId);

  @override
  void toggleFavorit(int produkId) => StatePengguna.toggleWishlist(produkId);

  @override
  Future<Hasil<void>> tambahKeTas({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    final respon = await LayananApi.tambahKeKeranjang(
      produkId: produkId,
      varianId: varianId,
      jumlah: jumlah,
    );
    return respon.berhasil
        ? Sukses<void>(null, tertunda: respon.tertunda)
        : Gagal(respon.message);
  }

  @override
  Future<void> sinkronkanKeranjang() => StatePengguna.sinkronkanKeranjang();

  @override
  Future<String?> muatTentangKami() async {
    final respon = await LayananApi.ambilPengaturanToko();
    if (!respon.berhasil || respon.data is! Map) return null;
    final md = (respon.data as Map)['tentang_kami_md']?.toString().trim();
    return (md == null || md.isEmpty) ? null : md;
  }
}
