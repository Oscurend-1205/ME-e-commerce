import '../../../../core/hasil.dart';
import '../../../../models/chat.dart';
import '../chat_repository.dart';
import '../pemilih_berkas_chat.dart';

/// Kirim foto atau dokumen sebagai lampiran chat.
class KirimLampiranChat {
  final ChatRepository _repo;
  const KirimLampiranChat(this._repo);

  Future<Hasil<PesanChat?>> foto(
    int percakapanId,
    BerkasChat berkas, {
    int? balasId,
  }) => _repo.kirimLampiran(
    percakapanId,
    jenis: 'gambar',
    balasId: balasId,
    bytes: berkas.bytes,
    filename: berkas.nama.isNotEmpty ? berkas.nama : 'foto.jpg',
  );

  Future<Hasil<PesanChat?>> dokumen(
    int percakapanId,
    BerkasChat berkas, {
    int? balasId,
  }) => _repo.kirimLampiran(
    percakapanId,
    jenis: 'dokumen',
    balasId: balasId,
    bytes: berkas.bytes,
    filename: berkas.nama,
    isi: berkas.nama,
  );
}
