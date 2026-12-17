import '../../../../core/hasil.dart';
import '../../../../models/produk.dart';
import '../chat_repository.dart';

class HapusPesanChat {
  final ChatRepository _repo;
  const HapusPesanChat(this._repo);

  Future<Hasil<void>> call(int percakapanId, int pesanId) =>
      _repo.hapusPesan(percakapanId, pesanId);
}

/// Beri tahu lawan bicara bahwa saya sedang mengetik.
class KirimMengetikChat {
  final ChatRepository _repo;
  const KirimMengetikChat(this._repo);

  Future<void> call(int percakapanId) => _repo.kirimMengetik(percakapanId);
}

class MuatProdukChat {
  final ChatRepository _repo;
  const MuatProdukChat(this._repo);

  Future<List<Produk>> call() => _repo.daftarProduk();
}
