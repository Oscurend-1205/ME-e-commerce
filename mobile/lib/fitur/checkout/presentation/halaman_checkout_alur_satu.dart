import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../enums.dart';
import '../../../models/keranjang.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/pressable_scale.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/transisi_geser.dart';
import '../../../widgets/widget_stepper_checkout.dart';
import '../data/checkout_repository_impl.dart';
import '../domain/checkout_repository.dart';
import '../domain/usecases/cek_kode_promo.dart';
import '../domain/usecases/muat_ringkasan_checkout.dart';
import 'checkout_ringkasan_controller.dart';
import 'halaman_checkout_alur_dua.dart';

/// Checkout Alur 01 — Review pesanan (design_mobile.md): header Navigasi +
/// stepper, item SoftCard, voucher pill, ringkasan, panel aksi bawah.
class HalamanCheckoutAlurSatu extends StatefulWidget {
  final List<int> selectedItemIds;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final CheckoutRepository repositori;

  const HalamanCheckoutAlurSatu({
    super.key,
    required this.selectedItemIds,
    this.repositori = const CheckoutRepositoryImpl(),
  });

  @override
  State<HalamanCheckoutAlurSatu> createState() =>
      _HalamanCheckoutAlurSatuState();
}

class _HalamanCheckoutAlurSatuState extends State<HalamanCheckoutAlurSatu> {
  late final CheckoutRingkasanController _c = CheckoutRingkasanController(
    muat: MuatRingkasanCheckout(widget.repositori),
    itemTerpilihIds: widget.selectedItemIds,
    cekPromo: CekKodePromo(widget.repositori),
  );
  final TextEditingController _kodePromoController = TextEditingController();

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.muat();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _kodePromoController.dispose();
    super.dispose();
  }

  void _lanjutKePengiriman() {
    final data = _c.data;
    if (data == null) return;

    Navigator.push(
      context,
      ruteGeser(
        HalamanCheckoutAlurDua(
          dataKeranjang: data,
          selectedItemIds: widget.selectedItemIds,
          daftarKurir: _c.kurir,
          daftarMetode: _c.metode,
          kodePromo: _c.promo?.kode,
        ),
      ),
    ).then((_) => _c.muat());
  }

  Future<void> _pakaiKodePromo() async {
    final kode = _kodePromoController.text.trim();
    if (kode.isEmpty || _c.sedangCekPromo) return;
    FocusScope.of(context).unfocus();
    final galat = await _c.pasangPromo(kode);
    if (!mounted) return;
    if (galat != null) {
      AppToast.tampilkan(context, pesan: galat, ikon: Icons.error_outline);
      return;
    }
    _kodePromoController.clear();
    AppToast.tampilkan(
      context,
      pesan:
          'Kode ${_c.promo!.kode} dipakai, hemat ${formatRupiah(_c.diskon)}.',
      ikon: Icons.sell_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Checkout',
            onKembali: () => Navigator.pop(context),
          ),
          headerPadding: AppSpace.s8,
          bodyPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          panelPadding: AppSpace.s8,
          panelEdgeToEdge: true,
          body: _bangunKonten(),
          bottomPanel: _c.keadaan == KeadaanMuat.berhasil
              ? _bangunPanelBawah()
              : null,
        );
      },
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    switch (_c.keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            const WidgetStepperCheckout(langkahAktif: 1),
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(
              height: 26,
              width: 160,
              radius: AppRadius.pillAll,
            ),
            const SizedBox(height: AppSpace.s16),
            for (var i = 0; i < 2; i++) ...[
              AppSkeleton(
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.cardAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
            ],
            AppSkeleton(
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
              ),
            ),
          ],
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat checkout.',
          onCobaLagi: _c.muat,
        );
      case KeadaanMuat.kosong:
        return AppEmptyState(
          ikon: Icons.shopping_bag_outlined,
          judul: 'Keranjang kosong',
          pesan: 'Tambahkan produk sebelum checkout.',
          labelAksi: 'Kembali',
          onAksi: () => Navigator.pop(context),
        );
      case KeadaanMuat.berhasil:
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            // Stepper
            const Padding(
              padding: EdgeInsets.zero,
              child: WidgetStepperCheckout(langkahAktif: 1),
            ),
            const SizedBox(height: AppSpace.s12),
            _bangunItemPesanan(masuk),
            _bangunVoucher(masuk),
            _bangunRingkasan(masuk),
          ],
        );
    }
  }

  // Item pesanan
  Widget _bangunItemPesanan(bool masuk) {
    final items = _c.data!.items;
    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulSection(
            judul: 'Item pesanan',
            aksi: '${_c.jumlahItem} barang',
            onAksi: null,
          ),
          const SizedBox(height: AppSpace.s8),
          for (var i = 0; i < items.length; i++) ...[
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerKartu * (i + 1),
              dari: const Offset(0, 20),
              child: _bangunKartuItem(items[i]),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
        ],
      ),
    );
  }

  Widget _bangunKartuItem(ItemKeranjang item) {
    final gambar = item.gambar != null && item.gambar!.trim().isNotEmpty
        ? '${Konstan.storageUrl}/${item.gambar}'
        : '${Konstan.storageUrl}/${item.produkId}.jpg';

    return SoftCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: AppRadius.thumbAll,
            child: Container(
              width: 72,
              height: 88,
              color: AppColors.surfaceMuted,
              child: FotoDummy.bangunGambar(
                url: gambar,
                fit: BoxFit.cover,
                cacheWidth: 240,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaProduk,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 14),
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  'Warna: ${item.warna}  ·  Ukuran: ${item.ukuran}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: AppSpace.s4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Jumlah: ${item.jumlah}',
                      style: AppText.caption.copyWith(fontSize: 12),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Flexible(
                      child: Text(
                        formatRupiah(item.subtotalItem),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.priceSmall.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Voucher / kode promo
  Widget _bangunVoucher(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 4,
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
            JudulSection(judul: 'Kode promosi'),
            const SizedBox(height: AppSpace.s4),
            if (_c.promo != null)
              _bangunPromoAktif()
            else
              ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: AppColors.divider,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _kodePromoController,
                          textCapitalization: TextCapitalization.characters,
                          style: AppText.title.copyWith(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Masukkan kode promo',
                            hintStyle: AppText.caption,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s16,
                            ),
                          ),
                          onSubmitted: (_) => _pakaiKodePromo(),
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: AppColors.divider,
                      ),
                      SizedBox(
                        height: 48,
                        child: PressableScale(
                          jenis: JenisTekan.chip,
                          onTap: _pakaiKodePromo,
                          semanticLabel: 'Pakai kode promo',
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s16,
                            ),
                            color: AppColors.primary,
                            child: Center(
                              child: _c.sedangCekPromo
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      'Pakai',
                                      style: AppText.title.copyWith(
                                        fontSize: 13,
                                        color: AppColors.onPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Kartu kode promo yang sedang dipakai, dengan tombol untuk melepasnya.
  Widget _bangunPromoAktif() {
    final promo = _c.promo!;
    return SoftCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s12,
      ),
      child: Row(
        children: [
          const Icon(Icons.sell_rounded, size: 20, color: AppColors.success),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promo.kode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 13),
                ),
                Text(
                  'Hemat ${formatRupiah(promo.diskon)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ),
          PressableScale(
            jenis: JenisTekan.chip,
            onTap: _c.lepasPromo,
            semanticLabel: 'Lepas kode promo',
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s8),
              child: Text(
                'Lepas',
                style: AppText.caption.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Ringkasan pembayaran
  Widget _bangunRingkasan(bool masuk) {
    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul * 5,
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
              JudulSection(
                judul: 'Ringkasan pembayaran',
                aksi: '${_c.jumlahItem} barang',
                onAksi: null,
              ),
              const SizedBox(height: AppSpace.s4),
              _barisRingkasan(
                'Subtotal produk',
                formatRupiah(_c.data!.subtotal),
              ),
              if (_c.diskon > 0) ...[
                const SizedBox(height: AppSpace.s8),
                _barisRingkasan(
                  'Diskon ${_c.promo!.kode}',
                  '-${formatRupiah(_c.diskon)}',
                ),
              ],
              const SizedBox(height: AppSpace.s8),
              _barisRingkasan(
                'Biaya penanganan',
                formatRupiah(_c.biayaPenanganan),
              ),
              const SizedBox(height: AppSpace.s16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpace.s16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total pembayaran',
                      style: AppText.label.copyWith(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(formatRupiah(_c.total), style: AppText.price),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text('Belum termasuk ongkos kirim', style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barisRingkasan(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(width: AppSpace.s8),
        Flexible(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _bangunPanelBawah() {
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total tagihan',
                style: AppText.label.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                formatRupiah(_c.total),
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
            constraints: const BoxConstraints(minWidth: 120, maxWidth: 160),
            child: PrimaryPillButton(
              label: 'Lanjut',
              ikonAkhir: Icons.arrow_forward_rounded,
              onPressed: _lanjutKePengiriman,
            ),
          ),
        ],
      ),
    );
  }
}
