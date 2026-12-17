import '../beranda_repository.dart';

class ToggleFavorit {
  final BerandaRepository _repo;
  const ToggleFavorit(this._repo);

  /// Balik status favorit; mengembalikan true bila kini menjadi favorit.
  bool call(int produkId) {
    final sebelumnya = _repo.apakahFavorit(produkId);
    _repo.toggleFavorit(produkId);
    return !sebelumnya;
  }
}
