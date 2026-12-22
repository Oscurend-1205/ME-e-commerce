import 'package:material_ui/material_ui.dart';
import '../../../enums.dart';
import '../../../models/alamat.dart';
import '../../../models/estimasi_checkout.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../../../models/metode_pembayaran.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/pressable_scale.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/transisi_geser.dart';
import '../../../widgets/widget_stepper_checkout.dart';
import '../../../core/hasil.dart';
import '../data/checkout_repository_impl.dart';
import '../domain/asal_pengiriman.dart';
import '../domain/aturan_pembayaran.dart';
import '../domain/checkout_repository.dart';
import '../domain/lanjutan_pembayaran.dart';
import '../domain/usecases/alihkan_ke_cod.dart';
import '../domain/usecases/bayar_sekarang.dart';
import '../domain/usecases/cek_kesehatan_midtrans.dart';
import 'checkout_pembayaran_controller.dart';
import 'info_asal_pengiriman.dart';
import '../../me_pay/data/me_pay_repository_impl.dart';
import '../../me_pay/domain/me_pay_repository.dart';
import '../../me_pay/domain/sinyal_me_pay.dart';
import '../../me_pay/domain/usecases/muat_dompet.dart';
import '../../me_pay/presentation/halaman_topup_me_pay.dart';
import '../../pembayaran/presentation/halaman_konfirmasi_cod.dart';
import '../../pembayaran/presentation/halaman_pembayaran.dart';
import '../../pembayaran/presentation/halaman_pembayaran_berhasil.dart';
import '../../riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';

/// Checkout Alur 03 — Metode pembayaran & submit (design_mobile.md): header
/// Navigasi + stepper, kartu tujuan pengiriman, kartu metode pembayaran
/// radio-style, rincian pembayaran, panel aksi bawah.
class HalamanCheckoutAlurTiga extends StatefulWidget {
  final DataKeranjang dataKeranjang;
  final EstimasiCheckout estimasiCheckout;
  final List<int> selectedItemIds;
  final Kurir? kurirTerpilih;
  final Alamat alamatTerpilih;

  /// Lokasi toko asal pengiriman (info saja; boleh null).
  final AsalPengiriman? asalPengiriman;
  final List<MetodePembayaran> daftarMetode;
  final bool kemasHadiah;
  final String kartuUcapan;
  final String? kodePromo;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final CheckoutRepository repositori;

  /// Sumber saldo ME Pay (dapat diganti di tes).
  final MePayRepository mePayRepositori;

  const HalamanCheckoutAlurTiga({
    super.key,
    required this.dataKeranjang,
    required this.estimasiCheckout,
    required this.selectedItemIds,
    this.kurirTerpilih,
    required this.alamatTerpilih,
    this.asalPengiriman,
    required this.daftarMetode,
    this.kemasHadiah = false,
    this.kartuUcapan = '',
    this.kodePromo,
    this.repositori = const CheckoutRepositoryImpl(),
    this.mePayRepositori = const MePayRepositoryImpl(),
  });

  @override
  State<HalamanCheckoutAlurTiga> createState() =>
      _HalamanCheckoutAlurTigaState();
}

class _HalamanCheckoutAlurTigaState extends State<HalamanCheckoutAlurTiga> {
  late final CheckoutPembayaranController _c = CheckoutPembayaranController(
    bayar: BayarSekarang(widget.repositori),
    cekMidtrans: CekKesehatanMidtrans(widget.repositori),
    alihkanKeCod: AlihkanKeCod(widget.repositori),
    semuaMetode: widget.daftarMetode,
    alamat: widget.alamatTerpilih,
    kurir: widget.kurirTerpilih,
    itemTerpilihIds: widget.selectedItemIds,
    kemasHadiah: widget.kemasHadiah,
    kartuUcapan: widget.kartuUcapan,
    kodePromo: widget.kodePromo,
    muatDompet: MuatDompet(widget.mePayRepositori),
    totalTagihan: widget.estimasiCheckout.total,
  );

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.mulai();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  int get _ongkir => widget.estimasiCheckout.ongkir;
  int get _subtotal => widget.estimasiCheckout.subtotal;
  int get _total => widget.estimasiCheckout.total;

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
    if (_c.kodeGalat != '422') return const SizedBox.shrink();

    const fieldsTampilInline = {
      'nama',
      'alamat',
      'catatan',
      'kurir_id',
      'metode_pembayaran_id',
    };
    final errorsLain = _c.errorsValidasi.entries
        .where((entry) => !fieldsTampilInline.contains(entry.key))
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        0,
        AppSpace.s8,
        0,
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
            if (_c.pesanGalat.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              Text(_c.pesanGalat, style: AppText.caption),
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
    final message = _c.pesanErrorUntuk({field});
    if (message == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s4),
      child: Text(
        '$label: $message',
        style: AppText.caption.copyWith(color: AppColors.danger, height: 1.4),
      ),
    );
  }

  Future<void> _bayarSekarang() async {
    if (_c.metodeTerpilih == null) {
      AppToast.tampilkan(
        context,
        pesan: 'Pilih metode pembayaran terlebih dahulu.',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }

    final hasil = await _c.bayar();
    if (!mounted || hasil == null) return;

    switch (hasil) {
      case Sukses(data: final lanjut):
        _lanjutkan(lanjut);
      case Gagal(:final pesan, :final kode):
        // Galat validasi (422) ditampilkan inline oleh controller.
        if (kode == '422') return;
        if (kode == '409') {
          _tampilkanDialogBentrok(pesan);
        } else {
          AppToast.tampilkan(
            context,
            pesan: pesan,
            ikon: Icons.error_outline_rounded,
            warnaIkon: AppColors.danger,
          );
        }
    }
  }

  /// Buka layar top up lalu muat ulang saldo ME Pay setelah kembali.
  Future<void> _topUpMePay() async {
    final dompet = _c.dompetMePay;
    if (dompet == null) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanTopUpMePay(
          dompet: dompet,
          repositori: widget.mePayRepositori,
        ),
      ),
    );
    if (mounted) await _c.muatSaldoMePay();
  }

  void _lanjutkan(LanjutanPembayaran lanjut) {
    final p = lanjut.pesanan;
    switch (lanjut) {
      case KonfirmasiCod():
        Navigator.pushReplacement(
          context,
          ruteGeser(
            HalamanKonfirmasiCod(pesananId: p.id, dataPesananAwal: p.mentah),
          ),
        );
      case FallbackMidtrans(:final pesanError):
        _tampilkanModalFallbackMidtrans(
          pesananId: p.id,
          nomorPesanan: p.nomorPesanan,
          pesanError: pesanError,
          total: p.total,
        );
      case BukaPembayaran():
        AppToast.tampilkan(
          context,
          pesan: 'Pesanan dibuat. Membuka pembayaran…',
          ikon: Icons.payment_rounded,
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanPembayaran(
              pesananId: p.id,
              snapToken: p.snapToken!,
              redirectUrl: p.redirectUrl,
              qrUrl: p.qrUrl,
              qrString: p.qrString,
              nomorPesanan: p.nomorPesanan,
              total: p.total,
            ),
          ),
        );
      case PembayaranMePayLunas():
        SinyalMePay.beritahu();
        AppToast.tampilkan(
          context,
          pesan: 'Pesanan berhasil dibayar dengan ME Pay.',
          ikon: Icons.account_balance_wallet_rounded,
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanPembayaranBerhasil(pesananId: p.id),
          ),
        );
      case PembayaranTidakDikenali():
        AppToast.tampilkan(
          context,
          pesan:
              'Respons pembayaran tidak dikenali. Periksa konfigurasi metode pembayaran di backend.',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
    }
  }

  void _tampilkanDialogBentrok(String pesan) {
    final bool isStokIssue = pesan.toLowerCase().contains('stok');
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.panelAll),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isStokIssue
                    ? 'Stok tidak mencukupi'
                    : 'Pemberitahuan transaksi',
                style: AppText.h2.copyWith(fontSize: 18),
              ),
              const SizedBox(height: AppSpace.s12),
              Text(pesan, style: AppText.body),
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
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final tanpaMetode = _c.keadaan == KeadaanMuat.kosong;
        return AppScaffold(
          headerPadding: AppSpace.s8,
          bodyPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          panelPadding: AppSpace.s8,
          panelEdgeToEdge: true,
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
          padding: EdgeInsets.zero,
          child: WidgetStepperCheckout(langkahAktif: 3),
        ),
        const SizedBox(height: AppSpace.s12),
        _bangunRingkasanPengiriman(masuk),
        _bangunRincianPembayaran(masuk),
        _bangunMetodePembayaran(masuk),
      ],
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
          0,
          AppSpace.s8,
          0,
          0,
        ),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.asalPengiriman != null) ...[
                InfoAsalPengiriman(asal: widget.asalPengiriman!),
                const SizedBox(height: AppSpace.s8),
              ],
              Text('Tujuan pengiriman', style: AppText.title),
              const SizedBox(height: AppSpace.s4),
              Text(
                '${widget.alamatTerpilih.nama} (${widget.alamatTerpilih.label})',
                style: AppText.title.copyWith(fontSize: 15),
              ),
              _bangunErrorField('nama', 'Nama penerima'),
              if (widget.alamatTerpilih.telepon.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(widget.alamatTerpilih.telepon, style: AppText.caption),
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
          0,
          AppSpace.s12,
          0,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_c.midtransGangguan) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppSpace.s8),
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
                        _c.pesanGangguanMidtrans ??
                            'Gateway Midtrans sedang gangguan. Kami sarankan Tunai di Tempat (COD).',
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            JudulSection(judul: 'Saluran pembayaran', aksi: 'Aman & terjamin'),
            const SizedBox(height: AppSpace.s4),
            _bangunPemilihMetode(),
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
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.panelAll),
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
                  final hasil = await _c.alihkanKeCod(pesananId);
                  if (!mounted) return;
                  switch (hasil) {
                    case Sukses(:final data):
                      Navigator.pushReplacement(
                        context,
                        ruteGeser(
                          HalamanKonfirmasiCod(
                            pesananId: pesananId,
                            dataPesananAwal: data,
                          ),
                        ),
                      );
                    case Gagal(:final pesan):
                      AppToast.tampilkan(
                        context,
                        pesan: pesan,
                        ikon: Icons.error_outline_rounded,
                        warnaIkon: AppColors.danger,
                      );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Kartu ringkas pemilih metode pembayaran — mengetuk membuka bottom sheet.
  Widget _bangunPemilihMetode() {
    final metode = _c.metodeTerpilih;
    final isCod = metode != null && AturanPembayaran.metodeCod(metode);
    final isMePay = metode != null && AturanPembayaran.metodeMePay(metode);
    final isCodExceeded =
        metode != null && AturanPembayaran.codMelebihiBatas(metode, _total);
    final kurangMePay = isMePay ? _c.kekuranganMePay : 0;
    final nonaktif = isCodExceeded || kurangMePay > 0;

    return PressableScale(
      jenis: JenisTekan.kartu,
      onTap: _tampilkanLembarMetode,
      semanticLabel: 'Pilih metode pembayaran',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12,
          vertical: AppSpace.s12,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.cardAll,
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.thumbAll,
              ),
              child: Icon(
                isCod
                    ? Icons.payments_outlined
                    : isMePay
                    ? Icons.account_balance_wallet_outlined
                    : Icons.credit_card_outlined,
                size: 20,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metode?.nama ?? 'Pilih metode pembayaran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(
                      fontSize: 14,
                      color: nonaktif
                          ? AppColors.onSurfaceMuted
                          : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metode == null
                        ? '${_c.metodeTersedia.length} metode tersedia'
                        : _deskripsiMetode(metode, isCodExceeded, kurangMePay),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: nonaktif
                          ? AppColors.danger
                          : AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.onSurfaceMuted,
            ),
          ],
        ),
      ),
    );
  }

  /// Bottom sheet berisi daftar metode pembayaran untuk dipilih satu.
  void _tampilkanLembarMetode() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.panel),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpace.s8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s16,
                    vertical: AppSpace.s12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pilih metode pembayaran',
                          style: AppText.title.copyWith(fontSize: 16),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'Tutup',
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s16,
                      0,
                      AppSpace.s16,
                      AppSpace.s16,
                    ),
                    shrinkWrap: true,
                    children: [
                      for (final metode in _c.metodeTersedia)
                        _bangunKartuMetode(
                          metode,
                          onSelected: () => Navigator.pop(ctx),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bangunKartuMetode(MetodePembayaran metode, {VoidCallback? onSelected}) {
    final terpilih = _c.metodeTerpilih?.id == metode.id;
    final isCod = AturanPembayaran.metodeCod(metode);
    final isCodExceeded = AturanPembayaran.codMelebihiBatas(metode, _total);
    final isMePay = AturanPembayaran.metodeMePay(metode);
    final kurangMePay = isMePay ? _c.kekuranganMePay : 0;
    final nonaktif = isCodExceeded || kurangMePay > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: PressableScale(
        jenis: JenisTekan.kartu,
        onTap: isCodExceeded
            ? () {
                AppToast.tampilkan(
                  context,
                  pesan: 'COD hanya berlaku untuk pesanan hingga Rp 2.500.000.',
                  ikon: Icons.info_outline_rounded,
                );
              }
            : kurangMePay > 0
            ? () {
                AppToast.tampilkan(
                  context,
                  pesan:
                      'Saldo ME Pay kurang ${formatRupiah(kurangMePay)}. Top up dulu atau pilih metode lain.',
                  ikon: Icons.info_outline_rounded,
                );
              }
            : () {
                _c.pilihMetode(metode);
                onSelected?.call();
              },
        semanticLabel: 'Pilih ${metode.nama}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: nonaktif
                ? AppColors.surfaceMuted.withValues(alpha: 0.5)
                : terpilih
                ? AppColors.primary.withValues(alpha: 0.06)
                : AppColors.surface,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: nonaktif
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
                child: _RadioDot(terpilih: terpilih, enabled: !nonaktif),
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
                              color: nonaktif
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
                        else if (isMePay)
                          Container(
                            margin: const EdgeInsets.only(left: AppSpace.s8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.info.withValues(alpha: 0.1),
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'SALDO',
                              style: AppText.label.copyWith(
                                color: AppColors.info,
                                fontSize: 10,
                              ),
                            ),
                          )
                        else if (_c.metodeTersedia.isNotEmpty &&
                            metode.id == _c.metodeTersedia.first.id &&
                            !_c.midtransGangguan)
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
                      _deskripsiMetode(metode, isCodExceeded, kurangMePay),
                      key: isMePay ? const Key('deskripsi_me_pay') : null,
                      style: AppText.caption.copyWith(
                        color: nonaktif
                            ? AppColors.danger
                            : AppColors.onSurfaceMuted,
                        height: 1.4,
                      ),
                    ),
                    if (isMePay && kurangMePay > 0) ...[
                      const SizedBox(height: AppSpace.s8),
                      SecondaryPillButton(
                        label: 'Top up saldo',
                        ikon: Icons.add_card_rounded,
                        onPressed: _topUpMePay,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _deskripsiMetode(
    MetodePembayaran metode,
    bool codMelebihiBatas,
    int kurangMePay,
  ) {
    if (AturanPembayaran.metodeMePay(metode)) {
      final dompet = _c.dompetMePay;
      if (dompet == null) {
        return _c.memuatSaldoMePay
            ? 'Memuat saldo ME Pay…'
            : 'Bayar instan dengan saldo ME Pay.';
      }
      final saldo = formatRupiah(dompet.saldo);
      return kurangMePay > 0
          ? 'Saldo $saldo — kurang ${formatRupiah(kurangMePay)} dari total pesanan.'
          : 'Saldo $saldo. Pesanan langsung lunas.';
    }
    if (metode.kode == 'midtrans') {
      return 'QRIS, Virtual Account, Kartu Kredit & E-Wallet';
    }
    if (AturanPembayaran.metodeCod(metode)) {
      return codMelebihiBatas
          ? 'Tidak tersedia: total pesanan melebihi batas maksimal COD Rp 2.500.000.'
          : 'Bayar tunai saat pesanan tiba. Maksimal Rp 2.500.000.';
    }
    return 'Bayar tunai saat pesanan tiba';
  }

  // Rincian pembayaran
  Widget _bangunRincianPembayaran(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 4,
      dari: const Offset(0, 20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          0,
          AppSpace.s12,
          0,
          AppSpace.s8,
        ),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rincian pembayaran', style: AppText.title),
              const SizedBox(height: AppSpace.s4),
              _barisRincian('Subtotal produk', formatRupiah(_subtotal)),
              if (widget.estimasiCheckout.diskon > 0) ...[
                const SizedBox(height: AppSpace.s8),
                _barisRincian(
                  'Diskon ${widget.estimasiCheckout.kodePromo ?? 'promo'}',
                  '-${formatRupiah(widget.estimasiCheckout.diskon)}',
                ),
              ],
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
              _barisRincian(
                'Biaya penanganan',
                formatRupiah(widget.estimasiCheckout.biayaPenanganan),
              ),
              const SizedBox(height: AppSpace.s12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s12,
                  vertical: AppSpace.s10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Total tagihan',
                      style: AppText.title.copyWith(fontSize: 14),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(formatRupiah(_total), style: AppText.price),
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

  Widget _barisRincian(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption,
          ),
        ),
        const SizedBox(width: AppSpace.s8),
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
    final memuat = _c.keadaan == KeadaanMuat.memuat;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.divider,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.divider.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total pembayaran',
                    style: AppText.label.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatRupiah(_total),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.priceSmall.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpace.s16),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 120,
                  maxWidth: 180,
                ),
                child: PrimaryPillButton(
                  label: 'Bayar sekarang',
                  loading: memuat,
                  onPressed: memuat ? null : _bayarSekarang,
                  ikonAkhir: Icons.arrow_forward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Dengan menekan Bayar Sekarang, Anda menyetujui Ketentuan Layanan & Kebijakan Privasi ME.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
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
          ? const Icon(
              Icons.check_rounded,
              size: 14,
              color: AppColors.onPrimary,
            )
          : null,
    );
  }
}
