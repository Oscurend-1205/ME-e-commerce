import '../../../../models/hero_banner.dart';
import '../beranda_repository.dart';

class MuatBannerBeranda {
  final BerandaRepository _repo;
  const MuatBannerBeranda(this._repo);

  List<HeroBannerModel> get tersimpan => _repo.bannerTersimpan;

  /// Banner terbaru dari server; null bila gagal/kosong.
  Future<List<HeroBannerModel>?> call() => _repo.muatBanner();
}
