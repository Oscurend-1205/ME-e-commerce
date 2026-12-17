import 'package:flutter/widgets.dart';

import '../domain/aturan_rincian_pesanan.dart';

/// Status sheet "ubah ke COD": alasan terpilih + teks bebas (tanpa setState).
class PilihanAlasanCod extends ChangeNotifier {
  final TextEditingController teks = TextEditingController();
  String? terpilih;

  bool get alasanLain => terpilih?.contains('lainnya') ?? false;

  String get alasanAkhir =>
      AturanRincianPesanan.alasanAkhir(terpilih, teks.text);

  void pilih(String alasan) {
    terpilih = alasan;
    notifyListeners();
  }

  @override
  void dispose() {
    teks.dispose();
    super.dispose();
  }
}
