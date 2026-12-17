import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/keranjang.dart';
import '../../../models/produk.dart';
import '../domain/usecases/hapus_item_keranjang.dart';
import '../domain/usecases/muat_keranjang.dart';
import '../domain/usecases/tambah_ke_keranjang.dart';
import '../domain/usecases/ubah_jumlah_item.dart';
import '../domain/usecases/ubah_varian_item.dart';

/// State & aksi layar tas belanja. Widget hanya membaca properti dan memanggil
/// metode di sini (tanpa setState maupun akses API langsung).
class KeranjangController extends ChangeNotifier {
  final MuatKeranjang _muat;
  final UbahJumlahItem _ubahJumlah;
  final UbahVarianItem _ubahVarian;
  final HapusItemKeranjang _hapus;
  final TambahKeKeranjang _tambah;

  /// Apakah pengguna sedang masuk (diinjeksi agar mudah dites).
  final bool Function() sudahLogin;

  /// Dipanggil dengan total jumlah barang di tas setiap kali isi tas dimuat.
  final void Function(int totalBarang) onJumlahTas;

  /// Dipanggil bila isi tas (id:jumlah) berubah, mis. untuk menyegarkan katalog.
  final VoidCallback onIsiBerubah;

  KeranjangController({
    required MuatKeranjang muat,
    required UbahJumlahItem ubahJumlah,
    required UbahVarianItem ubahVarian,
    required HapusItemKeranjang hapus,
    required TambahKeKeranjang tambah,
    required this.sudahLogin,
    required this.onJumlahTas,
    required this.onIsiBerubah,
  }) : _muat = muat,
       _ubahJumlah = ubahJumlah,
       _ubahVarian = ubahVarian,
       _hapus = hapus,
       _tambah = tambah;

  KeadaanMuat keadaan = KeadaanMuat.memuat;
  String pesanGalat = '';
  DataKeranjang? data;
  List<Produk> rekomendasi = [];
  final Set<int> itemTerpilihIds = {};
  bool sedangMemperbarui = false;

  bool _seleksiDiinisialisasi = false;
  String? _tandaIsiTas;
  bool _sudahDispose = false;

  // ------------------------------------------------------------- pemuatan

  /// Skeleton hanya pada pemuatan pertama; setelah itu data diganti senyap.
  Future<void> muat() async {
    if (!sudahLogin()) {
      onJumlahTas(0);
      data = null;
      itemTerpilihIds.clear();
      keadaan = KeadaanMuat.kosong;
      _beritahu();
      return;
    }

    if (data == null) {
      keadaan = KeadaanMuat.memuat;
      _beritahu();
    }

    switch (await _muat()) {
      case Sukses(data: final isi):
        final baru = isi.data;
        onJumlahTas(baru.items.fold<int>(0, (s, i) => s + i.jumlah));
        final tanda = baru.items.map((i) => '${i.id}:${i.jumlah}').join(',');
        if (_tandaIsiTas != tanda) {
          _tandaIsiTas = tanda;
          onIsiBerubah();
        }
        _perbaruiPilihan(baru);
        data = baru;
        if (isi.rekomendasi.isNotEmpty) rekomendasi = isi.rekomendasi;
        keadaan = KeadaanMuat.berhasil;
      case Gagal(:final pesan):
        pesanGalat = pesan;
        keadaan = KeadaanMuat.galat;
    }
    _beritahu();
  }

  /// Item tertunda (belum terkirim) belum bisa di-checkout, jadi tidak dipilih.
  void _perbaruiPilihan(DataKeranjang baru) {
    final idsBaru = baru.items
        .where((i) => !i.tertunda)
        .map((i) => i.id)
        .toSet();
    final idsLama =
        data?.items.where((i) => !i.tertunda).map((i) => i.id).toSet() ??
        <int>{};
    itemTerpilihIds.removeWhere((id) => !idsBaru.contains(id));
    if (!_seleksiDiinisialisasi) {
      itemTerpilihIds.addAll(idsBaru);
    } else {
      itemTerpilihIds.addAll(idsBaru.difference(idsLama));
    }
    _seleksiDiinisialisasi = true;
  }

  // ----------------------------------------------------------------- aksi

  /// Optimistik: tampilan berubah seketika, dikembalikan bila server menolak.
  Future<Hasil<void>> ubahJumlah(ItemKeranjang item, int jumlahBaru) async {
    if (jumlahBaru < 1) return const Sukses<void>(null);
    final sebelumnya = data;
    data = _gantiItem(item.id, item.denganJumlah(jumlahBaru));
    _beritahu();

    final hasil = await _ubahJumlah(item.id, jumlahBaru);
    if (hasil is Sukses<void>) {
      unawaited(muat());
    } else {
      data = sebelumnya;
      _beritahu();
    }
    return hasil;
  }

  Future<Hasil<void>> ubahVarian(
    ItemKeranjang item, {
    required int varianId,
    required int jumlah,
  }) async {
    final hasil = await _ubahVarian(
      item.id,
      varianId: varianId,
      jumlah: jumlah,
    );
    if (hasil is Sukses<void>) unawaited(muat());
    return hasil;
  }

  /// [optimistik] true: item langsung hilang dari layar dan kembali bila gagal.
  Future<Hasil<void>> hapus(
    ItemKeranjang item, {
    bool optimistik = true,
  }) async {
    final sebelumnya = data;
    if (optimistik) {
      itemTerpilihIds.remove(item.id);
      data = _gantiItem(item.id, null);
      _beritahu();
    }

    final hasil = await _hapus(item.id);
    if (hasil is Sukses<void>) {
      unawaited(muat());
    } else if (optimistik) {
      data = sebelumnya;
      _beritahu();
    }
    return hasil;
  }

  Future<void> kosongkan() async {
    final items = data?.items;
    if (items == null || items.isEmpty) return;
    sedangMemperbarui = true;
    _beritahu();
    await _hapus.semua(items);
    sedangMemperbarui = false;
    _beritahu();
    unawaited(muat());
  }

  Future<Hasil<Produk>> ambilProdukLengkap(int id) =>
      _tambah.ambilProdukLengkap(id);

  Future<Hasil<void>> tambah({
    required int produkId,
    int varianId = 0,
    int jumlah = 1,
  }) async {
    final hasil = await _tambah(
      produkId: produkId,
      varianId: varianId,
      jumlah: jumlah,
    );
    if (hasil is Sukses<void>) unawaited(muat());
    return hasil;
  }

  // -------------------------------------------------------------- pilihan

  Iterable<ItemKeranjang> get itemDapatDipilih =>
      (data?.items ?? const <ItemKeranjang>[]).where((i) => !i.tertunda);

  bool get semuaItemTerpilih =>
      itemDapatDipilih.isNotEmpty &&
      itemDapatDipilih.every((i) => itemTerpilihIds.contains(i.id));

  Iterable<ItemKeranjang> get _terpilih =>
      (data?.items ?? const <ItemKeranjang>[]).where(
        (i) => itemTerpilihIds.contains(i.id),
      );

  int get subtotal => _terpilih.fold<int>(0, (t, i) => t + i.subtotalItem);

  int get jumlahItem => _terpilih.fold<int>(0, (t, i) => t + i.jumlah);

  void ubahPilihanSemua() {
    if (semuaItemTerpilih) {
      itemTerpilihIds.clear();
    } else {
      itemTerpilihIds
        ..clear()
        ..addAll(itemDapatDipilih.map((i) => i.id));
    }
    _beritahu();
  }

  void ubahPilihanItem(ItemKeranjang item, bool terpilih) {
    if (terpilih) {
      itemTerpilihIds.add(item.id);
    } else {
      itemTerpilihIds.remove(item.id);
    }
    _beritahu();
  }

  // ------------------------------------------------------------- internal

  /// Salinan data tas dengan satu item diganti ([pengganti] null = dihapus).
  DataKeranjang? _gantiItem(int id, ItemKeranjang? pengganti) {
    final lama = data;
    if (lama == null) return null;
    final items = <ItemKeranjang>[
      for (final i in lama.items)
        if (i.id != id) i else ?pengganti,
    ];
    return DataKeranjang(
      items: items,
      subtotal: items.fold<int>(0, (s, i) => s + i.subtotalItem),
    );
  }

  void _beritahu() {
    if (!_sudahDispose) notifyListeners();
  }

  @override
  void dispose() {
    _sudahDispose = true;
    super.dispose();
  }
}
