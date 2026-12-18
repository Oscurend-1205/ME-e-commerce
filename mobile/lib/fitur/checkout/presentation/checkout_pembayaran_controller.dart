import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/alamat.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import '../domain/aturan_pembayaran.dart';
import '../domain/lanjutan_pembayaran.dart';
import '../domain/permintaan_checkout.dart';
import '../domain/usecases/alihkan_ke_cod.dart';
import '../domain/usecases/bayar_sekarang.dart';
import '../domain/usecases/cek_kesehatan_midtrans.dart';
import '../../me_pay/domain/dompet_me_pay.dart';
import '../../me_pay/domain/usecases/muat_dompet.dart';

/// State layar metode pembayaran & submit (langkah 3 checkout).
class CheckoutPembayaranController extends ChangeNotifier {
  final BayarSekarang _bayar;
  final CekKesehatanMidtrans _cekMidtrans;
  final AlihkanKeCod _alihkanKeCod;
  final MuatDompet? _muatDompet;

  /// Total tagihan (dipakai membandingkan dengan saldo ME Pay).
  final int totalTagihan;

  final Alamat alamat;
  final Kurir? kurir;
  final List<int> itemTerpilihIds;
  final bool kemasHadiah;
  final String kartuUcapan;
  final String? kodePromo;

  CheckoutPembayaranController({
    required BayarSekarang bayar,
    required CekKesehatanMidtrans cekMidtrans,
    required AlihkanKeCod alihkanKeCod,
    required List<MetodePembayaran> semuaMetode,
    required this.alamat,
    required this.kurir,
    required this.itemTerpilihIds,
    this.kemasHadiah = false,
    this.kartuUcapan = '',
    this.kodePromo,
    String? kunciIdempoten,
    MuatDompet? muatDompet,
    this.totalTagihan = 0,
  }) : _muatDompet = muatDompet,
       _bayar = bayar,
       _cekMidtrans = cekMidtrans,
       _alihkanKeCod = alihkanKeCod,
       metodeTersedia = AturanPembayaran.tersedia(semuaMetode),
       _kunciIdempoten = kunciIdempoten ?? const Uuid().v4() {
    metodeTerpilih = metodeTersedia.isNotEmpty ? metodeTersedia.first : null;
    if (metodeTersedia.isEmpty) keadaan = KeadaanMuat.kosong;
  }

  final List<MetodePembayaran> metodeTersedia;
  MetodePembayaran? metodeTerpilih;
  KeadaanMuat keadaan = KeadaanMuat.berhasil;
  String kodeGalat = '';
  String pesanGalat = '';
  Map<String, String> errorsValidasi = {};
  bool midtransGangguan = false;
  String? pesanGangguanMidtrans;

  final String _kunciIdempoten;
  bool _sudahDispose = false;

  bool get sedangMemproses => keadaan == KeadaanMuat.memuat;
  bool get tanpaMetode => keadaan == KeadaanMuat.kosong;

  // --------------------------------------------------------------- awal

  Future<void> mulai() async {
    // Saldo ME Pay dimuat paralel; tidak menunda pemeriksaan Midtrans.
    muatSaldoMePay();
    final gangguan = await _cekMidtrans();
    if (gangguan == null || _sudahDispose) return;
    midtransGangguan = true;
    pesanGangguanMidtrans = gangguan.pesan;
    // Otomatis pilih COD sebagai fallback cerdas.
    if (metodeTersedia.isNotEmpty) {
      metodeTerpilih = metodeTersedia.firstWhere(
        AturanPembayaran.metodeCod,
        orElse: () => metodeTersedia.first,
      );
    }
    _beritahu();
  }

  // ------------------------------------------------------------ ME Pay

  DompetMePay? dompetMePay;
  bool memuatSaldoMePay = false;

  bool get adaMePay => metodeTersedia.any(AturanPembayaran.metodeMePay);

  /// Kekurangan saldo ME Pay untuk [totalTagihan]; 0 bila cukup atau saldo belum diketahui
  /// (server tetap menjadi penentu akhir).
  int get kekuranganMePay => dompetMePay?.kekuranganUntuk(totalTagihan) ?? 0;

  Future<void> muatSaldoMePay() async {
    final muat = _muatDompet;
    if (muat == null || !adaMePay || memuatSaldoMePay) return;

    memuatSaldoMePay = true;
    _beritahu();
    final hasil = await muat();
    if (_sudahDispose) return;

    memuatSaldoMePay = false;
    if (hasil case Sukses(:final data)) dompetMePay = data;
    _beritahu();
  }

  // ------------------------------------------------------------ pilihan

  void pilihMetode(MetodePembayaran metode) {
    metodeTerpilih = metode;
    _bersihkanGalatValidasi();
    _beritahu();
  }

  void _bersihkanGalatValidasi() {
    if (kodeGalat != '422') return;
    kodeGalat = '';
    pesanGalat = '';
    errorsValidasi = {};
    keadaan = KeadaanMuat.berhasil;
  }

  // ------------------------------------------------------------- aksi

  /// Buat pesanan. Mengembalikan langkah berikutnya (Sukses) atau galat
  /// untuk ditampilkan UI; galat validasi (422) tersimpan di controller.
  /// Mengembalikan null bila belum ada metode atau proses sedang berjalan.
  Future<Hasil<LanjutanPembayaran>?> bayar() async {
    final metode = metodeTerpilih;
    if (metode == null || sedangMemproses) return null;

    if (AturanPembayaran.metodeMePay(metode) && kekuranganMePay > 0) {
      return const Gagal(
        'Saldo ME Pay tidak mencukupi. Silakan top up terlebih dahulu.',
        kode: '409',
      );
    }

    keadaan = KeadaanMuat.memuat;
    kodeGalat = '';
    pesanGalat = '';
    errorsValidasi = {};
    _beritahu();

    final hasil = await _bayar(
      PermintaanCheckout(
        alamat: alamat,
        kurir: kurir,
        metode: metode,
        itemKeranjangIds: itemTerpilihIds,
        kemasHadiah: kemasHadiah,
        kartuUcapan: kartuUcapan,
        kodePromo: kodePromo,
        kunciIdempoten: _kunciIdempoten,
      ),
    );

    switch (hasil) {
      case Sukses():
        keadaan = KeadaanMuat.berhasil;
      case Gagal(:final pesan, :final kode, :final errors):
        keadaan = KeadaanMuat.galat;
        kodeGalat = kode;
        if (kode == '422') {
          pesanGalat = pesan;
          errorsValidasi = petakanErrorsValidasi(errors);
        }
    }
    _beritahu();
    return hasil;
  }

  /// Alihkan pesanan yang gagal di Midtrans menjadi COD.
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(int pesananId) async {
    keadaan = KeadaanMuat.memuat;
    _beritahu();
    final hasil = await _alihkanKeCod(pesananId);
    keadaan = hasil is Sukses ? KeadaanMuat.berhasil : KeadaanMuat.galat;
    _beritahu();
    return hasil;
  }

  // ------------------------------------------------------------ validasi

  /// Pesan galat gabungan untuk [fields], atau null bila tidak ada.
  String? pesanErrorUntuk(Set<String> fields) {
    final pesan = errorsValidasi.entries
        .where((e) => fields.contains(e.key))
        .map((e) => e.value)
        .toList();
    return pesan.isEmpty ? null : pesan.join('\n');
  }

  /// Ubah galat validasi server menjadi satu pesan per kolom.
  @visibleForTesting
  static Map<String, String> petakanErrorsValidasi(
    Map<String, dynamic>? errors,
  ) {
    if (errors == null) return {};

    final hasil = <String, String>{};
    for (final entry in errors.entries) {
      final kolom = entry.key.startsWith('item_keranjang_ids.')
          ? 'item_keranjang_ids'
          : entry.key;
      final nilai = entry.value;
      final pesan = nilai is List
          ? nilai.map((e) => e.toString()).join('\n')
          : nilai.toString();
      if (pesan.isNotEmpty) {
        hasil.update(kolom, (lama) => '$lama\n$pesan', ifAbsent: () => pesan);
      }
    }
    return hasil;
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
