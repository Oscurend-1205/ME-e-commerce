import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../../../../models/produk.dart';
import '../aturan_chat.dart';
import '../chat_repository.dart';

/// Kirim pesan teks (dengan balasan/tag) atau bagikan produk katalog.
class KirimPesanChat {
  final ChatRepository _repo;
  const KirimPesanChat(this._repo);

  Future<Hasil<PesanChat?>> teks(
    int percakapanId,
    String isi, {
    int? balasId,
    List<int> tagIds = const [],
  }) => _repo.kirimPesan(percakapanId, isi, balasId: balasId, tagIds: tagIds);

  Future<Hasil<PesanChat?>> produk(int percakapanId, Produk produk) =>
      _repo.kirimPesan(
        percakapanId,
        AturanChat.teksBagikanProduk(produk),
        jenis: 'produk',
        produkId: produk.id,
      );
}
