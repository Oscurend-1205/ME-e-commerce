import 'package:flutter/widgets.dart';

import '../../../core/hasil.dart';
import '../../../models/produk.dart';
import '../domain/aturan_produk_admin.dart';
import '../domain/usecases/simpan_produk.dart';

/// Satu baris varian pada form (memegang controller teksnya).
class ItemVarianForm {
  final int? id;
  final TextEditingController ukuran;
  final TextEditingController warna;
  final TextEditingController stok;

  ItemVarianForm({
    this.id,
    String ukuran = '',
    String warna = '',
    String stok = '0',
  }) : ukuran = TextEditingController(text: ukuran),
       warna = TextEditingController(text: warna),
       stok = TextEditingController(text: stok);

  VarianInput keInput() => VarianInput(
    id: id,
    ukuran: ukuran.text,
    warna: warna.text,
    stok: stok.text,
  );

  void dispose() {
    ukuran.dispose();
    warna.dispose();
    stok.dispose();
  }
}

/// Status form tambah/ubah produk: kolom teks, varian, tombol simpan.
class FormProdukController extends ChangeNotifier {
  final Produk? produk;
  final SimpanProduk _simpan;

  late final TextEditingController nama;
  late final TextEditingController harga;
  late final TextEditingController kategori;
  late final TextEditingController bahan;
  late final TextEditingController merek;
  late final TextEditingController deskripsi;
  late final TextEditingController gambar;

  bool tersedia = true;
  bool sedangMenyimpan = false;
  final List<ItemVarianForm> daftarVarian = [];

  bool _dibuang = false;

  FormProdukController({this.produk, required SimpanProduk simpan})
    : _simpan = simpan {
    final p = produk;
    nama = TextEditingController(text: p?.nama ?? '');
    harga = TextEditingController(text: p != null ? '${p.harga}' : '');
    kategori = TextEditingController(text: p?.kategori ?? '');
    bahan = TextEditingController(text: p?.bahan ?? '');
    merek = TextEditingController(text: p?.merek ?? '');
    deskripsi = TextEditingController(text: p?.deskripsi ?? '');
    gambar = TextEditingController(text: p?.gambar ?? '');
    tersedia = p?.tersedia ?? true;

    final varian = p?.varian;
    if (varian != null && varian.isNotEmpty) {
      for (final v in varian) {
        daftarVarian.add(
          ItemVarianForm(
            id: v.id,
            ukuran: v.ukuran,
            warna: v.warna,
            stok: '${v.stok}',
          ),
        );
      }
    } else {
      daftarVarian.add(ItemVarianForm());
    }
  }

  bool get modeUbah => produk != null;

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  void ubahTersedia(bool v) {
    tersedia = v;
    _kabari();
  }

  void tambahBarisVarian() {
    daftarVarian.add(ItemVarianForm());
    _kabari();
  }

  void hapusBarisVarian(int index) {
    daftarVarian.removeAt(index).dispose();
    _kabari();
  }

  FormProdukInput keInput() => FormProdukInput(
    nama: nama.text,
    harga: harga.text,
    kategori: kategori.text,
    bahan: bahan.text,
    merek: merek.text,
    deskripsi: deskripsi.text,
    gambar: gambar.text,
    tersedia: tersedia,
    varian: daftarVarian.map((v) => v.keInput()).toList(),
  );

  /// Pesan galat varian (bila tidak layak dikirim), null bila layak.
  String? galatVarian() => AturanProdukAdmin.periksaVarian(
    daftarVarian.map((v) => v.keInput()).toList(),
  );

  /// Form harus sudah lolos validasi lokal dan [galatVarian] null.
  Future<Hasil<void>> simpan() async {
    sedangMenyimpan = true;
    _kabari();
    final hasil = await _simpan(keInput(), id: produk?.id);
    sedangMenyimpan = false;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    nama.dispose();
    harga.dispose();
    kategori.dispose();
    bahan.dispose();
    merek.dispose();
    deskripsi.dispose();
    gambar.dispose();
    for (final v in daftarVarian) {
      v.dispose();
    }
    super.dispose();
  }
}
