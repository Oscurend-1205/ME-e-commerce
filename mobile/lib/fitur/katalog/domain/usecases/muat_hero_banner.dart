import '../../../../models/hero_banner.dart';
import '../katalog_repository.dart';

class MuatHeroBanner {
  final KatalogRepository _repo;
  const MuatHeroBanner(this._repo);

  List<HeroBannerModel> get tersimpan => _repo.heroBannerTersimpan;

  /// Null bila gagal atau kosong; pemanggil memakai banner bawaan.
  Future<List<HeroBannerModel>?> call() => _repo.muatHeroBanner();

  /// Banner bawaan bila server belum/tidak memberi data.
  static const HeroBannerModel bawaan = HeroBannerModel(
    id: 1,
    judul: 'ME MINIMALISM',
    subjudul:
        'Eksplorasi siluet bersih, material linen premium, dan palet monokrom abadi.',
    koleksi: 'ATELIER ÉDITION 2026',
    gambar: 'hero-banner.jpg',
    gambarUrl: '',
    urutan: 1,
  );
}
