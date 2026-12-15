import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../enums.dart';
import '../models/alamat.dart';
import '../models/estimasi_checkout.dart';
import '../models/keranjang.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../services/layanan_api.dart';
import '../theme.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/transisi_geser.dart';
import '../widgets/widget_stepper_checkout.dart';
import 'halaman_konfirmasi_cod.dart';
import 'halaman_pembayaran.dart';
import 'halaman_pembayaran_berhasil.dart';
import 'halaman_riwayat_pesanan.dart';
import '../services/pengendali_tampilan.dart';

/// Halaman Checkout Alur 03 — Metode Pembayaran & Submit.
/// Desain mengikuti cek-checkout3.html.
/// Seluruh data referensi (keranjang, kurir, metode pembayaran, alamat)
/// sudah dibawa dari langkah sebelumnya sehingga halaman ini
/// langsung tampil tanpa loading.
class HalamanCheckoutAlurTiga extends StatefulWidget {
  final DataKeranjang dataKeranjang;
  final EstimasiCheckout estimasiCheckout;
  final List<int> selectedItemIds;
  final Kurir? kurirTerpilih;
  final Alamat alamatTerpilih;
  final List<MetodePembayaran> daftarMetode;
  final bool kemasHadiah;
  final String kartuUcapan;

  const HalamanCheckoutAlurTiga({
    super.key,
    required this.dataKeranjang,
    required this.estimasiCheckout,
    required this.selectedItemIds,
    this.kurirTerpilih,
    required this.alamatTerpilih,
    required this.daftarMetode,
    this.kemasHadiah = false,
    this.kartuUcapan = '',
  });

  @override
  State<HalamanCheckoutAlurTiga> createState() =>
      _HalamanCheckoutAlurTigaState();
}

class _HalamanCheckoutAlurTigaState extends State<HalamanCheckoutAlurTiga> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  MetodePembayaran? _metodeTerpilihFinal;
  KeadaanMuat _keadaanCheckout = KeadaanMuat.berhasil;
  String _kodeGalatCheckout = '';
  String _pesanGalatCheckout = '';
  Map<String, String> _errorsValidasiCheckout = {};
  String? _kunciIdempotenSaatIni;
  bool _midtransGangguan = false;
  String? _pesanGangguanMidtrans;

  // Hanya tampilkan Midtrans dan COD.
  List<MetodePembayaran> get _metodeTersedia {
    return widget.daftarMetode.where((metode) {
      final kode = metode.kode.toLowerCase().trim();
      return kode == 'midtrans' ||
          kode == 'tunai_di_tempat' ||
          kode == 'cod' ||
          kode == 'cash_on_delivery' ||
          kode == 'cash-on-delivery';
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _kunciIdempotenSaatIni = const Uuid().v4();
    _metodeTerpilihFinal = _metodeTersedia.isNotEmpty
        ? _metodeTersedia.first
        : null;
    if (_metodeTersedia.isEmpty) {
      _keadaanCheckout = KeadaanMuat.kosong;
    }
    _cekKesehatanMidtrans();
  }

  Future<void> _cekKesehatanMidtrans() async {
    try {
      final respon = await LayananApi.cekStatusMidtrans();
      if (respon.berhasil && respon.data != null) {
        final data = respon.data as Map<String, dynamic>;
        final bool tersedia = data['tersedia'] == true;
        if (!tersedia && mounted) {
          _tampilan.perbarui(() {
            _midtransGangguan = true;
            _pesanGangguanMidtrans = data['pesan'] as String?;
            // Otomatis pilih metode COD sebagai fallback cerdas
            final codMetode = _metodeTersedia.firstWhere(
              (m) =>
                  m.kode == 'tunai_di_tempat' ||
                  m.kode.contains('cod') ||
                  m.kode.contains('tunai'),
              orElse: () => _metodeTersedia.first,
            );
            _metodeTerpilihFinal = codMetode;
          });
        }
      }
    } catch (_) {}
  }

  int get _ongkir => widget.estimasiCheckout.ongkir;
  int get _subtotal => widget.estimasiCheckout.subtotal;
  int get _total => widget.estimasiCheckout.total;

  Map<String, String> _petakanErrorsValidasi(Map<String, dynamic>? errors) {
    if (errors == null) return {};

    final hasil = <String, String>{};
    for (final entry in errors.entries) {
      final field = entry.key.startsWith('item_keranjang_ids.')
          ? 'item_keranjang_ids'
          : entry.key;
      final value = entry.value;
      final message = value is List
          ? value.map((item) => item.toString()).join('\n')
          : value.toString();
      if (message.isNotEmpty) {
        hasil.update(
          field,
          (existing) => '$existing\n$message',
          ifAbsent: () => message,
        );
      }
    }
    return hasil;
  }

  String? _pesanErrorUntuk(Set<String> fields) {
    final messages = _errorsValidasiCheckout.entries
        .where((entry) => fields.contains(entry.key))
        .map((entry) => entry.value)
        .toList();
    return messages.isEmpty ? null : messages.join('\n');
  }

  String _labelFieldValidasi(String field) {
    switch (field) {
      case 'nama':
        return 'Nama penerima';
      case 'alamat':
        return 'Alamat pengiriman';
      case 'catatan':
        return 'Catatan pesanan';
      case 'kurir_id':
        return 'Kurir pengiriman';
      case 'metode_pembayaran_id':
        return 'Metode pembayaran';
      case 'item_keranjang_ids':
        return 'Item pesanan';
      default:
        return field;
    }
  }

  Widget _bangunPesanValidasiCheckout() {
    if (_kodeGalatCheckout != '422') return const SizedBox.shrink();

    const fieldsTampilInline = {
      'nama',
      'alamat',
      'catatan',
      'kurir_id',
      'metode_pembayaran_id',
    };
    final errorsLain = _errorsValidasiCheckout.entries
        .where((entry) => !fieldsTampilInline.contains(entry.key))
        .toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Periksa kembali data checkout',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: TemaAplikasi.errorColor,
            ),
          ),
          if (_pesanGalatCheckout.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _pesanGalatCheckout,
              style: const TextStyle(
                fontSize: 12,
                color: TemaAplikasi.secondary,
              ),
            ),
          ],
          for (final entry in errorsLain) ...[
            const SizedBox(height: 4),
            Text(
              '${_labelFieldValidasi(entry.key)}: ${entry.value}',
              style: const TextStyle(
                fontSize: 12,
                color: TemaAplikasi.errorColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bangunErrorField(String field, String label) {
    final message = _pesanErrorUntuk({field});
    if (message == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        '$label: $message',
        style: const TextStyle(
          fontSize: 12,
          color: TemaAplikasi.errorColor,
          height: 1.4,
        ),
      ),
    );
  }

  void _bersihkanGalatValidasiCheckout() {
    if (_kodeGalatCheckout != '422') return;
    _kodeGalatCheckout = '';
    _pesanGalatCheckout = '';
    _errorsValidasiCheckout = {};
    _keadaanCheckout = KeadaanMuat.berhasil;
  }

  Future<void> _bayarSekarang() async {
    if (_metodeTerpilihFinal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih metode pembayaran terlebih dahulu.'),
          backgroundColor: TemaAplikasi.primary,
        ),
      );
      return;
    }

    if (_keadaanCheckout == KeadaanMuat.memuat) return;
    _tampilan.perbarui(() {
      _keadaanCheckout = KeadaanMuat.memuat;
      _kodeGalatCheckout = '';
      _pesanGalatCheckout = '';
      _errorsValidasiCheckout = {};
    });

    final alamatLengkap = widget.alamatTerpilih.alamat;
    final catatan = [
      if (widget.alamatTerpilih.catatan.isNotEmpty)
        'Catatan alamat: ${widget.alamatTerpilih.catatan}',
      if (widget.kemasHadiah) 'Kemas sebagai hadiah',
      if (widget.kartuUcapan.isNotEmpty) 'Kartu ucapan: ${widget.kartuUcapan}',
    ].join('\n');

    final kurirTerpilih = widget.kurirTerpilih;
    final respon = await LayananApi.checkout(
      kunciIdempoten: _kunciIdempotenSaatIni!,
      nama: widget.alamatTerpilih.nama,
      alamat: alamatLengkap,
      // Alamat dari buku alamat: backend memakai data tersimpan (snapshot penerima)
      alamatId: widget.alamatTerpilih.serverId,
      telepon: widget.alamatTerpilih.telepon,
      catatan: catatan.isEmpty ? null : catatan,
      kurirId: kurirTerpilih?.id ?? 0,
      metodePembayaranId: _metodeTerpilihFinal!.id,
      itemKeranjangIds: widget.selectedItemIds,
      ongkirRajaOngkir:
          (kurirTerpilih != null && kurirTerpilih.isRajaOngkir)
              ? kurirTerpilih.tarif
              : null,
      kurirLayanan:
          (kurirTerpilih != null && kurirTerpilih.isRajaOngkir)
              ? '${kurirTerpilih.nama}${kurirTerpilih.wilayah.isNotEmpty ? ' (${kurirTerpilih.wilayah})' : ''}'
              : null,
    );

    if (!mounted) return;
    if (respon.berhasil && respon.data != null) {
      _tampilan.perbarui(() => _keadaanCheckout = KeadaanMuat.berhasil);
      final pesananMap = respon.data as Map<String, dynamic>;
      final int pesananId = pesananMap['id'] is int
          ? pesananMap['id'] as int
          : int.tryParse(pesananMap['id'].toString()) ?? 0;

      final kodeMetode = _metodeTerpilihFinal?.kode ?? '';
      final redirectUrl = pesananMap['redirect_url'] as String?;
      final snapToken = pesananMap['snap_token'] as String?;
      final nomorPesanan = pesananMap['nomor_pesanan'] as String? ?? '';
      final total = pesananMap['total'] is int
          ? pesananMap['total'] as int
          : int.tryParse(pesananMap['total'].toString()) ?? 0;

      final qrUrl = pesananMap['qr_url'] as String?;
      final qrString = pesananMap['qr_string'] as String?;
      final bool isCod =
          kodeMetode == 'tunai_di_tempat' ||
          kodeMetode == 'cod' ||
          kodeMetode == 'cash_on_delivery' ||
          kodeMetode == 'cash-on-delivery';

      if (isCod) {
        Navigator.pushReplacement(
          context,
          ruteGeser(
            HalamanKonfirmasiCod(
              pesananId: pesananId,
              dataPesananAwal: pesananMap,
            ),
          ),
        );
        return;
      }

      // Deteksi error pada Midtrans: tawarkan fallback ke COD
      if (kodeMetode == 'midtrans' &&
          (pesananMap['error_midtrans'] != null ||
              snapToken == null ||
              snapToken.isEmpty)) {
        _tampilkanModalFallbackMidtrans(
          pesananId: pesananId,
          nomorPesanan: nomorPesanan,
          pesanError:
              pesananMap['error_midtrans']?.toString() ??
              'Gateway Midtrans sedang tidak dapat dihubungi.',
          total: total,
        );
        return;
      }

      if (kodeMetode == 'midtrans' &&
          snapToken != null &&
          snapToken.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan berhasil dibuat. Membuka Midtrans...'),
            backgroundColor: TemaAplikasi.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanPembayaran(
              pesananId: pesananId,
              snapToken: snapToken,
              redirectUrl: redirectUrl,
              qrUrl: qrUrl,
              qrString: qrString,
              nomorPesanan: nomorPesanan,
              total: total,
            ),
          ),
        );
      } else if (kodeMetode == 'midtrans' &&
          ((qrUrl != null && qrUrl.isNotEmpty) ||
              (qrString != null && qrString.isNotEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan berhasil dibuat. Membuka pembayaran...'),
            backgroundColor: TemaAplikasi.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanPembayaran(
              pesananId: pesananId,
              snapToken: snapToken ?? '',
              redirectUrl: redirectUrl,
              qrUrl: qrUrl,
              qrString: qrString,
              nomorPesanan: nomorPesanan,
              total: total,
            ),
          ),
        );
      } else if (isCod) {
        Navigator.pushReplacement(
          context,
          ruteGeser(HalamanPembayaranBerhasil(pesananId: pesananId)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Respons pembayaran tidak dikenali. Periksa konfigurasi metode pembayaran di backend.',
            ),
            backgroundColor: TemaAplikasi.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      if (respon.code == '422') {
        _tampilan.perbarui(() {
          _keadaanCheckout = KeadaanMuat.galat;
          _kodeGalatCheckout = respon.code;
          _pesanGalatCheckout = respon.message;
          _errorsValidasiCheckout = _petakanErrorsValidasi(respon.errors);
        });
        return;
      }
      _tampilan.perbarui(() {
        _keadaanCheckout = KeadaanMuat.galat;
        _kodeGalatCheckout = respon.code;
      });
      if (respon.code == '409') {
        final bool isStokIssue = respon.message.toLowerCase().contains('stok');
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: TemaAplikasi.surfaceWhite,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(2),
            ),
            title: Text(
              isStokIssue ? 'Stok Tidak Mencukupi' : 'Pemberitahuan Transaksi',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: TemaAplikasi.primary,
              ),
            ),
            content: Text(
              respon.message,
              style: const TextStyle(
                color: TemaAplikasi.secondary,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'MENGERTI',
                  style: TextStyle(
                    color: TemaAplikasi.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(respon.message),
            backgroundColor: TemaAplikasi.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
    final tanpaMetode = _keadaanCheckout == KeadaanMuat.kosong;
    return Scaffold(
      backgroundColor: TemaAplikasi.surfaceBright,
      body: tanpaMetode ? _bangunErrorTanpaMetode() : _bangunKonten(),
      bottomNavigationBar: tanpaMetode ? null : _bangunBilahBawah(),
    );
  },
    );
  }

  // 1. Error State: tidak ada metode pembayaran tersedia
  Widget _bangunErrorTanpaMetode() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: TemaAplikasi.secondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Metode pembayaran belum tersedia',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: TemaAplikasi.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Kembali ke langkah sebelumnya dan coba lagi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'KEMBALI',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Header Bar & Stepper (Langkah 03)
  Widget _bangunHeader() {
    return Container(
      width: double.infinity,
      color: TemaAplikasi.surfaceBright,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(2),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back,
                            size: 18,
                            color: TemaAplikasi.secondary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Kembali ke Pengiriman',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                              color: TemaAplikasi.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    'LANGKAH 03 / 03',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Metode Pembayaran',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: TemaAplikasi.primary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Pilih kanal pembayaran terenkripsi untuk merampungkan pesanan Anda',
                style: TextStyle(
                  fontSize: 12,
                  color: TemaAplikasi.secondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const WidgetStepperCheckout(langkahAktif: 3),
            ],
          ),
        ),
      ),
    );
  }

  // 3. Security & Trust Reassurance
  Widget _bangunJaminanKeamanan() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: TemaAplikasi.surfaceWhite,
      child: const Row(
        children: [
          Icon(Icons.lock_outline, size: 16, color: TemaAplikasi.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Enkripsi SSL 256-Bit • Transaksi Terverifikasi & Terlindungi',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w500,
                color: TemaAplikasi.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Shipping Recap Summary
  Widget _bangunRingkasanPengiriman() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      color: TemaAplikasi.surfaceWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TUJUAN PENGIRIMAN',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.4,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.alamatTerpilih.nama} (${widget.alamatTerpilih.label})',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: TemaAplikasi.primary,
            ),
          ),
          _bangunErrorField('nama', 'Nama penerima'),
          if (widget.alamatTerpilih.telepon.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              widget.alamatTerpilih.telepon,
              style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
            ),
          ],
          _bangunErrorField('alamat_id', 'Alamat pengiriman'),
          const SizedBox(height: 4),
          Text(
            widget.alamatTerpilih.alamat,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
          ),
          _bangunErrorField('alamat', 'Alamat pengiriman'),
          _bangunErrorField('catatan', 'Catatan pesanan'),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 16,
                color: TemaAplikasi.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${widget.kurirTerpilih?.nama ?? 'Kurir'} • ${_ongkir == 0 ? 'Gratis' : formatRupiah(_ongkir)}',
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.primary,
                  ),
                ),
              ),
            ],
          ),
          _bangunErrorField('kurir_id', 'Kurir pengiriman'),
          if (widget.kemasHadiah) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.card_giftcard_outlined,
                  size: 16,
                  color: TemaAplikasi.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.kartuUcapan.isNotEmpty
                        ? 'Kemas Sebagai Hadiah (Dengan Kartu Ucapan)'
                        : 'Kemas Sebagai Hadiah (ME Signature Box)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // 5. Payment Methods List
  Widget _bangunMetodePembayaran() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_midtransGangguan) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFFF57F17),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pesanGangguanMidtrans ??
                          'Gateway Midtrans sedang mengalami gangguan. Kami menyarankan menggunakan metode Tunai di Tempat (COD).',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5D4037),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'PILIH SALURAN PEMBAYARAN',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.4,
                  color: TemaAplikasi.secondary,
                ),
              ),
              Text(
                'Aman & Terjamin',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.4,
                  color: TemaAplikasi.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._metodeTersedia.map((metode) => _bangunKartuMetode(metode)),
          _bangunErrorField('metode_pembayaran_id', 'Metode pembayaran'),
        ],
      ),
    );
  }

  void _tampilkanModalFallbackMidtrans({
    required int pesananId,
    required String nomorPesanan,
    required String pesanError,
    required int total,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: TemaAplikasi.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: TemaAplikasi.warningColor,
              size: 24,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Layanan Midtrans Bermasalah',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: TemaAplikasi.primary,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pesanan #$nomorPesanan berhasil tersimpan, namun gateway pembayaran online Midtrans saat ini mengalami gangguan koneksi.',
              style: const TextStyle(
                fontSize: 13,
                color: TemaAplikasi.secondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9F7F5),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFE2DDD8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Solusi Cepat (Fallback COD):',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Anda dapat langsung mengalihkan pesanan ini ke metode Tunai di Tempat (COD) sebesar ${formatRupiah(total)} agar pesanan segera diverifikasi dan dikemas oleh atelier.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.secondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const HalamanRiwayatPesanan(),
                ),
              );
            },
            child: const Text(
              'LIHAT PESANAN',
              style: TextStyle(color: TemaAplikasi.secondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              _tampilan.perbarui(() => _keadaanCheckout = KeadaanMuat.memuat);
              final responFallback = await LayananApi.fallbackCod(
                pesananId: pesananId,
                alasan: 'Fallback otomatis dari gangguan Midtrans di checkout',
              );
              if (mounted) {
                if (responFallback.berhasil) {
                  _tampilan.perbarui(() => _keadaanCheckout = KeadaanMuat.berhasil);
                  Navigator.pushReplacement(
                    context,
                    ruteGeser(
                      HalamanKonfirmasiCod(
                        pesananId: pesananId,
                        dataPesananAwal:
                            responFallback.data as Map<String, dynamic>?,
                      ),
                    ),
                  );
                } else {
                  _tampilan.perbarui(() => _keadaanCheckout = KeadaanMuat.galat);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(responFallback.message),
                      backgroundColor: TemaAplikasi.errorColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: TemaAplikasi.primary,
              foregroundColor: TemaAplikasi.onPrimary,
              elevation: 0,
            ),
            child: const Text('ALIHKAN KE METODE COD'),
          ),
        ],
      ),
    );
  }

  Widget _bangunKartuMetode(MetodePembayaran metode) {
    final terpilih = _metodeTerpilihFinal?.id == metode.id;
    final isCod =
        metode.kode == 'tunai_di_tempat' ||
        metode.kode.contains('cod') ||
        metode.kode.contains('tunai');
    final isCodExceeded = isCod && _total > 2500000;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCodExceeded
            ? const Color(0xFFFAFAFA)
            : TemaAplikasi.surfaceWhite,
        border: Border.all(
          color: isCodExceeded
              ? TemaAplikasi.borderGray
              : (terpilih
                    ? TemaAplikasi.primary
                    : TemaAplikasi.surfaceContainerHigh),
          width: terpilih ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: isCodExceeded
            ? () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Metode Tunai di Tempat (COD) hanya berlaku untuk pesanan hingga Rp 2.500.000.',
                    ),
                    backgroundColor: TemaAplikasi.primary,
                  ),
                );
              }
            : () => _tampilan.perbarui(() {
                _metodeTerpilihFinal = metode;
                _bersihkanGalatValidasiCheckout();
              }),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 3),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCodExceeded
                        ? TemaAplikasi.borderGray
                        : (terpilih
                              ? TemaAplikasi.primary
                              : TemaAplikasi.surfaceContainerHigh),
                    width: 2,
                  ),
                ),
                child: terpilih
                    ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: TemaAplikasi.primary,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            metode.nama,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isCodExceeded
                                  ? TemaAplikasi.secondary
                                  : TemaAplikasi.primary,
                            ),
                          ),
                        ),
                        if (isCod)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              border: Border.all(
                                color: const Color(0xFFBBF7D0),
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: const Text(
                              'Tunai',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: Color(0xFF166534),
                              ),
                            ),
                          )
                        else if (_metodeTersedia.isNotEmpty &&
                            metode.id == _metodeTersedia.first.id &&
                            !_midtransGangguan)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            color: TemaAplikasi.surfaceContainer,
                            child: const Text(
                              'Rekomendasi',
                              style: TextStyle(
                                fontSize: 9,
                                letterSpacing: 1.2,
                                color: TemaAplikasi.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metode.kode == 'midtrans'
                          ? 'QRIS, Virtual Account (BCA, Mandiri, BNI, BRI), Kartu Kredit & E-Wallet'
                          : isCod
                          ? (isCodExceeded
                                ? 'Tidak tersedia: Total pesanan (${formatRupiah(_total)}) melebihi batas maksimal COD (Rp 2.500.000).'
                                : 'Bayar tunai kepada kurir saat pesanan tiba di alamat Anda. Maksimal Rp 2.500.000.')
                          : 'Bayar tunai kepada kurir saat pesanan tiba di alamat Anda',
                      style: TextStyle(
                        fontSize: 12,
                        color: isCodExceeded
                            ? TemaAplikasi.errorColor
                            : TemaAplikasi.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 6. Final Breakdown Calculation Table
  Widget _bangunRincianPembayaran() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      color: TemaAplikasi.surfaceWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RINCIAN PEMBAYARAN',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.4,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 10),
          _barisRincian('Subtotal Produk', formatRupiah(_subtotal)),
          const SizedBox(height: 8),
          _barisRincian(
            'Pengiriman ${widget.kurirTerpilih?.nama ?? 'Kurir'}',
            _ongkir == 0 ? 'Bebas Biaya' : formatRupiah(_ongkir),
          ),
          if (widget.kemasHadiah) ...[
            const SizedBox(height: 8),
            _barisRincian('Kemas Hadiah & Pita ME', 'Bebas Biaya'),
          ],
          const SizedBox(height: 8),
          _barisRincian('Pajak PPN 11%', 'Sudah Termasuk'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: TemaAplikasi.surfaceContainerHigh, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL TAGIHAN',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.4,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Sudah termasuk PPN 11%',
                    style: TextStyle(
                      fontSize: 11,
                      color: TemaAplikasi.mutedGray,
                    ),
                  ),
                ],
              ),
              Text(
                formatRupiah(_total),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.3,
                  color: TemaAplikasi.primary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _barisRincian(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
        ),
        Text(
          nilai,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: TemaAplikasi.primary,
          ),
        ),
      ],
    );
  }

  Widget _bangunKonten() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _bangunPesanValidasiCheckout(),
        _bangunHeader(),
        _bangunJaminanKeamanan(),
        _bangunRingkasanPengiriman(),
        const SizedBox(height: 8),
        _bangunMetodePembayaran(),
        const SizedBox(height: 8),
        _bangunRincianPembayaran(),
        const SizedBox(height: 80), // Ruang untuk bilah bawah
      ],
    );
  }

  // 7. Sticky Bottom Action Area
  Widget _bangunBilahBawah() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: TemaAplikasi.surfaceWhite.withValues(alpha: 0.95),
        border: const Border(
          top: BorderSide(color: TemaAplikasi.surfaceContainerHigh),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'TOTAL PEMBAYARAN',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    color: TemaAplikasi.secondary,
                  ),
                ),
                Text(
                  formatRupiah(_total),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                    color: TemaAplikasi.primary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _keadaanCheckout == KeadaanMuat.memuat
                    ? null
                    : _bayarSekarang,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TemaAplikasi.primary,
                  foregroundColor: TemaAplikasi.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                child: _keadaanCheckout == KeadaanMuat.memuat
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: TemaAplikasi.onPrimary,
                          strokeWidth: 2,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'BAYAR SEKARANG',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 2.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 18),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Dengan menekan Bayar Sekarang, Anda menyetujui Ketentuan Layanan & Kebijakan Privasi ME Atelier.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: TemaAplikasi.secondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}
