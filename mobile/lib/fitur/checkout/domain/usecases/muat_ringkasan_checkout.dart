import '../../../../core/hasil.dart';
import '../../../../models/keranjang.dart';
import '../../../../models/kurir.dart';
import '../../../../models/metode_pembayaran.dart';
import '../checkout_repository.dart';

/// Data yang dibutuhkan langkah review pesanan.
class RingkasanCheckout {
  /// Hanya item yang dipilih di tas, dengan subtotal dihitung ulang.
  final DataKeranjang keranjang;
  final List<Kurir> kurir;
  final List<MetodePembayaran> metode;

  final int biayaPenanganan;

  const RingkasanCheckout(
    this.keranjang,
    this.kurir,
    this.metode, {
    this.biayaPenanganan = 0,
  });

  bool get kosong => keranjang.items.isEmpty;
  int get jumlahBarang => keranjang.items.fold(0, (t, i) => t + i.jumlah);
}

class MuatRingkasanCheckout {
  final CheckoutRepository _repo;
  const MuatRingkasanCheckout(this._repo);

  Future<Hasil<RingkasanCheckout>> call(List<int> itemTerpilihIds) async {
    final hasil = await Future.wait([
      _repo.keranjang(),
      _repo.kurir(),
      _repo.metodePembayaran(),
    ]);
    final penanganan = await _repo.biayaPenanganan();

    // Galat pertama (urutan: tas, kurir, metode) menjadi pesan untuk pengguna.
    for (final h in hasil) {
      if (h case Gagal(:final pesan, :final kode, :final errors)) {
        return Gagal(pesan, kode: kode, errors: errors);
      }
    }

    final tas = (hasil[0] as Sukses<DataKeranjang>).data;
    final kurir = (hasil[1] as Sukses<List<Kurir>>).data;
    final metode = (hasil[2] as Sukses<List<MetodePembayaran>>).data;

    final terpilih = tas.items
        .where((i) => itemTerpilihIds.contains(i.id))
        .toList();
    final keranjang = DataKeranjang(
      items: terpilih,
      subtotal: terpilih.fold(0, (t, i) => t + i.subtotalItem),
    );
    return Sukses(
      RingkasanCheckout(keranjang, kurir, metode, biayaPenanganan: penanganan),
    );
  }
}
