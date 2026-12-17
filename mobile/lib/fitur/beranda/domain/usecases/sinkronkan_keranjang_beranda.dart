import '../beranda_repository.dart';

class SinkronkanKeranjangBeranda {
  final BerandaRepository _repo;
  const SinkronkanKeranjangBeranda(this._repo);

  Future<void> call() => _repo.sinkronkanKeranjang();
}
