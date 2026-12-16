import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../enums.dart';
import '../models/alamat.dart';
import '../models/estimasi_checkout.dart';
import '../models/keranjang.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import '../widgets/transisi_geser.dart';
import '../widgets/widget_stepper_checkout.dart';
import 'halaman_konfirmasi_cod.dart';
import 'halaman_pembayaran.dart';
import 'halaman_pembayaran_berhasil.dart';
import 'halaman_riwayat_pesanan.dart';

/// Checkout Alur 03 — Metode pembayaran & submit (design_mobile.md): header
/// Navigasi + stepper, kartu tujuan pengiriman, kartu metode pembayaran
/// radio-style, rincian pembayaran, panel aksi bawah.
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

  bool _animasiMasuk = true;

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
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s8,
        AppSpace.layar,
        AppSpace.s4,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: AppRadius.cardAll,
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Periksa kembali data checkout',
              style: AppText.title.copyWith(
                fontSize: 14,
                color: AppColors.danger,
              ),
            ),
            if (_pesanGalatCheckout.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              Text(_pesanGalatCheckout, style: AppText.caption),
            ],
            for (final entry in errorsLain) ...[
              const SizedBox(height: AppSpace.s4),
              Text(
                '${_labelFieldValidasi(entry.key)}: ${entry.value}',
                style: AppText.caption.copyWith(color: AppColors.danger),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bangunErrorField(String field, String label) {
    final message = _pesanErrorUntuk({field});
    if (message == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s4),
      child: Text(
        '$label: $message',
        style: AppText.caption.copyWith(color: AppColors.danger, height: 1.4),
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
      AppToast.tampilkan(
        context,
        pesan: 'Pilih metode pembayaran terlebih dahulu.',
        ikon: Icons.info_outline_rounded,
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
        AppToast.tampilkan(
          context,
          pesan: 'Pesanan dibuat. Membuka pembayaran…',
          ikon: Icons.payment_rounded,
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
        AppToast.tampilkan(
          context,
          pesan: 'Pesanan dibuat. Membuka pembayaran…',
          ikon: Icons.payment_rounded,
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
        AppToast.tampilkan(
          context,
          pesan:
              'Respons pembayaran tidak dikenali. Periksa konfigurasi metode pembayaran di backend.',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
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
          builder: (ctx) => Dialog(
            backgroundColor: AppColors.surface,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.panelAll,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isStokIssue ? 'Stok tidak mencukupi' : 'Pemberitahuan transaksi',
                    style: AppText.h2.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(respon.message, style: AppText.body),
                  const SizedBox(height: AppSpace.s24),
                  PrimaryPillButton(
                    label: 'Mengerti',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        AppToast.tampilkan(
          context,
          pesan: respon.message,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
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
        return AppScaffold(
          header: tanpaMetode
              ? null
              : HeaderNavigasi(
                  judul: 'Pembayaran',
                  onKembali: () => Navigator.pop(context),
                ),
          body: tanpaMetode ? _bangunErrorTanpaMetode() : _bangunKonten(),
          bottomPanel: tanpaMetode ? null : _bangunPanelBawah(),
        );
      },
    );
  }

  // Error state: tidak ada metode pembayaran
  Widget _bangunErrorTanpaMetode() {
    return AppEmptyState(
      ikon: Icons.payment_outlined,
      judul: 'Metode pembayaran belum tersedia',
      pesan: 'Kembali ke langkah sebelumnya dan coba lagi.',
      labelAksi: 'Kembali',
      onAksi: () => Navigator.pop(context),
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _bangunPesanValidasiCheckout(),
        // Stepper
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: WidgetStepperCheckout(langkahAktif: 3),
        ),
        const SizedBox(height: AppSpace.s8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pembayaran', style: AppText.h2.copyWith(fontSize: 20)),
                const SizedBox(height: AppSpace.s4),
                Text(
                  'Pilih kanal pembayaran untuk merampungkan pesanan Anda',
                  style: AppText.body,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        _bangunJaminanKeamanan(masuk),
        _bangunRingkasanPengiriman(masuk),
        _bangunMetodePembayaran(masuk),
        _bangunRincianPembayaran(masuk),
        const SizedBox(height: AppSpace.s24),
      ],
    );
  }

  // Jaminan keamanan
  Widget _bangunJaminanKeamanan(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul,
      dari: const Offset(0, 16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        child: SoftCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s16,
            vertical: AppSpace.s12,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.onSurface,
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Text(
                  'Transaksi terenkripsi dan terverifikasi',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Ringkasan pengiriman
  Widget _bangunRingkasanPengiriman(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 2,
      dari: const Offset(0, 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.layar,
          AppSpace.s16,
          AppSpace.layar,
          0,
        ),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tujuan pengiriman', style: AppText.title),
              const SizedBox(height: AppSpace.s8),
              Text(
                '${widget.alamatTerpilih.nama} (${widget.alamatTerpilih.label})',
                style: AppText.title.copyWith(fontSize: 15),
              ),
              _bangunErrorField('nama', 'Nama penerima'),
              if (widget.alamatTerpilih.telepon.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  widget.alamatTerpilih.telepon,
                  style: AppText.caption,
                ),
              ],
              _bangunErrorField('alamat_id', 'Alamat pengiriman'),
              const SizedBox(height: AppSpace.s4),
              Text(
                widget.alamatTerpilih.alamat,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption,
              ),
              _bangunErrorField('alamat', 'Alamat pengiriman'),
              _bangunErrorField('catatan', 'Catatan pesanan'),
              const SizedBox(height: AppSpace.s12),
              Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    size: 18,
                    color: AppColors.onSurface,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      '${widget.kurirTerpilih?.nama ?? 'Kurir'} · ${_ongkir == 0 ? 'Gratis' : formatRupiah(_ongkir)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                  ),
                ],
              ),
              _bangunErrorField('kurir_id', 'Kurir pengiriman'),
              if (widget.kemasHadiah) ...[
                const SizedBox(height: AppSpace.s12),
                Row(
                  children: [
                    const Icon(
                      Icons.card_giftcard_outlined,
                      size: 18,
                      color: AppColors.onSurface,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Text(
                        widget.kartuUcapan.isNotEmpty
                            ? 'Kemas sebagai hadiah (dengan kartu ucapan)'
                            : 'Kemas sebagai hadiah (kotak ME Signature)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Metode pembayaran
  Widget _bangunMetodePembayaran(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 3,
      dari: const Offset(0, 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.layar,
          AppSpace.s24,
          AppSpace.layar,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_midtransGangguan) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppSpace.s12),
                padding: const EdgeInsets.all(AppSpace.s12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.warning,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Text(
                        _pesanGangguanMidtrans ??
                            'Gateway Midtrans sedang gangguan. Kami sarankan Tunai di Tempat (COD).',
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            JudulSection(
              judul: 'Saluran pembayaran',
              aksi: 'Aman & terjamin',
            ),
            const SizedBox(height: AppSpace.s12),
            ..._metodeTersedia.map((metode) => _bangunKartuMetode(metode)),
            _bangunErrorField('metode_pembayaran_id', 'Metode pembayaran'),
          ],
        ),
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
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.panelAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 26,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      'Layanan Midtrans bermasalah',
                      style: AppText.h2.copyWith(fontSize: 17),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              Text(
                'Pesanan #$nomorPesanan berhasil tersimpan, namun gateway pembayaran online Midtrans sedang gangguan.',
                style: AppText.body,
              ),
              const SizedBox(height: AppSpace.s16),
              Container(
                padding: const EdgeInsets.all(AppSpace.s12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solusi cepat (fallback COD):',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'Pesanan ini bisa dialihkan ke Tunai di Tempat (COD) sebesar ${formatRupiah(total)} agar segera diverifikasi.',
                      style: AppText.caption.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              SecondaryPillButton(
                label: 'Lihat pesanan',
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HalamanRiwayatPesanan(),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpace.s8),
              PrimaryPillButton(
                label: 'Alihkan ke COD',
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
                      AppToast.tampilkan(
                        context,
                        pesan: responFallback.message,
                        ikon: Icons.error_outline_rounded,
                        warnaIkon: AppColors.danger,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: PressableScale(
        jenis: JenisTekan.kartu,
        onTap: isCodExceeded
            ? () {
                AppToast.tampilkan(
                  context,
                  pesan:
                      'COD hanya berlaku untuk pesanan hingga Rp 2.500.000.',
                  ikon: Icons.info_outline_rounded,
                );
              }
            : () => _tampilan.perbarui(() {
                  _metodeTerpilihFinal = metode;
                  _bersihkanGalatValidasiCheckout();
                }),
        semanticLabel: 'Pilih ${metode.nama}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: isCodExceeded
                ? AppColors.surfaceMuted.withValues(alpha: 0.5)
                : terpilih
                    ? AppColors.primary.withValues(alpha: 0.06)
                    : AppColors.surface,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: isCodExceeded
                  ? AppColors.divider
                  : terpilih
                      ? AppColors.primary
                      : AppColors.divider,
              width: terpilih ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s2),
                child: _RadioDot(
                  terpilih: terpilih,
                  enabled: !isCodExceeded,
                ),
              ),
              const SizedBox(width: AppSpace.s12),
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
                            style: AppText.title.copyWith(
                              color: isCodExceeded
                                  ? AppColors.onSurfaceMuted
                                  : AppColors.onSurface,
                            ),
                          ),
                        ),
                        if (isCod)
                          Container(
                            margin: const EdgeInsets.only(left: AppSpace.s8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'TUNAI',
                              style: AppText.label.copyWith(
                                color: AppColors.success,
                                fontSize: 10,
                              ),
                            ),
                          )
                        else if (_metodeTersedia.isNotEmpty &&
                            metode.id == _metodeTersedia.first.id &&
                            !_midtransGangguan)
                          Container(
                            margin: const EdgeInsets.only(left: AppSpace.s8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'Rekomendasi',
                              style: AppText.label.copyWith(fontSize: 10),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      metode.kode == 'midtrans'
                          ? 'QRIS, Virtual Account, Kartu Kredit & E-Wallet'
                          : isCod
                              ? (isCodExceeded
                                  ? 'Tidak tersedia: total pesanan melebihi batas maksimal COD Rp 2.500.000.'
                                  : 'Bayar tunai saat pesanan tiba. Maksimal Rp 2.500.000.')
                              : 'Bayar tunai saat pesanan tiba',
                      style: AppText.caption.copyWith(
                        color: isCodExceeded
                            ? AppColors.danger
                            : AppColors.onSurfaceMuted,
                        height: 1.4,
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

  // Rincian pembayaran
  Widget _bangunRincianPembayaran(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 4,
      dari: const Offset(0, 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.layar,
          AppSpace.s24,
          AppSpace.layar,
          AppSpace.s8,
        ),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rincian pembayaran', style: AppText.title),
              const SizedBox(height: AppSpace.s12),
              _barisRincian('Subtotal produk', formatRupiah(_subtotal)),
              const SizedBox(height: AppSpace.s8),
              _barisRincian(
                'Pengiriman ${widget.kurirTerpilih?.nama ?? 'Kurir'}',
                _ongkir == 0 ? 'Bebas biaya' : formatRupiah(_ongkir),
              ),
              if (widget.kemasHadiah) ...[
                const SizedBox(height: AppSpace.s8),
                _barisRincian('Kemas hadiah & pita ME', 'Bebas biaya'),
              ],
              const SizedBox(height: AppSpace.s8),
              _barisRincian('Pajak PPN 11%', 'Sudah termasuk'),
              const SizedBox(height: AppSpace.s16),
              Container(
                padding: const EdgeInsets.all(AppSpace.s12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total tagihan',
                          style: AppText.label.copyWith(color: AppColors.onSurface),
                        ),
                        Text(
                          'Sudah termasuk PPN 11%',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                    Text(formatRupiah(_total), style: AppText.price),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barisRincian(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.caption),
        Text(
          nilai,
          style: AppText.body.copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _bangunPanelBawah() {
    final memuat = _keadaanCheckout == KeadaanMuat.memuat;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Total pembayaran', style: AppText.label),
              const SizedBox(width: AppSpace.s8),
              Flexible(
                child: Text(
                  formatRupiah(_total),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.priceSmall.copyWith(fontSize: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          PrimaryPillButton(
            label: 'Bayar sekarang',
            loading: memuat,
            onPressed: memuat ? null : _bayarSekarang,
            ikonAkhir: Icons.arrow_forward_rounded,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Dengan menekan Bayar Sekarang, Anda menyetujui Ketentuan Layanan & Kebijakan Privasi ME.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}

/// Radio dot lingkaran untuk pilihan metode pembayaran.
class _RadioDot extends StatelessWidget {
  final bool terpilih;
  final bool enabled;

  const _RadioDot({required this.terpilih, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: terpilih ? AppColors.primary : Colors.transparent,
        border: Border.all(
          color: !enabled
              ? AppColors.divider
              : terpilih
                  ? AppColors.primary
                  : AppColors.onSurfaceMuted,
          width: 2,
        ),
      ),
      child: terpilih
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary)
          : null,
    );
  }
}
