import '../../../../core/hasil.dart';
import '../../../../models/alamat.dart';
import '../alamat_repository.dart';
import '../aturan_alamat.dart';

/// Menyimpan alamat dari form.
///
/// * Kota RajaOngkir wajib (agar ongkir dapat dihitung).
/// * [simpanKeAkun] false → alamat sekali pakai: dikembalikan apa adanya.
class SimpanAlamat {
  final AlamatRepository _repo;
  const SimpanAlamat(this._repo);

  Future<Hasil<Alamat>> call(
    Alamat alamat, {
    required bool simpanKeAkun,
  }) async {
    final kota = alamat.kotaId;
    if (kota == null || kota.trim().isEmpty) {
      return const Gagal(AturanAlamat.pesanKotaWajib, kode: kodeKotaWajib);
    }
    if (!simpanKeAkun) return Sukses(alamat);
    final hasil = await _repo.simpan(alamat);
    if (hasil case Gagal(:final pesan, :final kode, :final errors)) {
      return Gagal(
        pesan.isNotEmpty ? pesan : 'Gagal menyimpan alamat.',
        kode: kode,
        errors: errors,
      );
    }
    return hasil;
  }

  static const kodeKotaWajib = 'kota_wajib';
}
