import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../enums.dart';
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
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import '../widgets/transisi_geser.dart';
import '../widgets/widget_stepper_checkout.dart';
import 'halaman_checkout_alur_dua.dart';

/// Checkout Alur 01 — Review pesanan (design_mobile.md): header Navigasi +
/// stepper, item SoftCard, voucher pill, ringkasan, panel aksi bawah.
class HalamanCheckoutAlurSatu extends StatefulWidget {
  final List<int> selectedItemIds;

  const HalamanCheckoutAlurSatu({
    super.key,
    required this.selectedItemIds,
  });

  @override
  State<HalamanCheckoutAlurSatu> createState() => _HalamanCheckoutAlurSatuState();
}

class _HalamanCheckoutAlurSatuState extends State<HalamanCheckoutAlurSatu> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final TextEditingController _kodePromoController = TextEditingController();

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  String _pesanGalat = '';

  DataKeranjang? _dataKeranjang;
  List<Kurir> _daftarKurir = [];
  List<MetodePembayaran> _daftarMetode = [];

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _muatData();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _kodePromoController.dispose();
    super.dispose();
  }

  Future<void> _muatData() async {
    _tampilan.perbarui(() {
      _keadaan = KeadaanMuat.memuat;
    });

    final hasil = await Future.wait([
      LayananApi.ambilKeranjang(),
      LayananApi.ambilKurir(),
      LayananApi.ambilMetodePembayaran(),
    ]);

    if (!mounted) return;

    final responKeranjang = hasil[0];
    final responKurir = hasil[1];
    final responMetode = hasil[2];

    final responGagal = [responKeranjang, responKurir, responMetode]
        .where((respon) => !respon.berhasil)
        .toList();

    if (responGagal.isNotEmpty) {
      final respon = responGagal.first;
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.galat;
        _pesanGalat = respon.message;
      });
      return;
    }

    final keranjangLengkap = DataKeranjang.fromJson(
      responKeranjang.data as Map<String, dynamic>,
    );
    final itemsTerpilih = keranjangLengkap.items
        .where((item) => widget.selectedItemIds.contains(item.id))
        .toList();
    final dataKeranjang = DataKeranjang(
      items: itemsTerpilih,
      subtotal: itemsTerpilih.fold<int>(
        0,
        (total, item) => total + item.subtotalItem,
      ),
    );

    if (dataKeranjang.items.isEmpty) {
      _tampilan.perbarui(() {
        _dataKeranjang = dataKeranjang;
        _keadaan = KeadaanMuat.kosong;
      });
      return;
    }

    final kurirList = (responKurir.data as List? ?? [])
        .map((k) => Kurir.fromJson(k as Map<String, dynamic>))
        .toList();
    final metodeList = (responMetode.data as List? ?? [])
        .map((m) => MetodePembayaran.fromJson(m as Map<String, dynamic>))
        .toList();

    _tampilan.perbarui(() {
      _dataKeranjang = dataKeranjang;
      _daftarKurir = kurirList;
      _daftarMetode = metodeList;
      _keadaan = KeadaanMuat.berhasil;
    });
  }

  int get _total => _dataKeranjang?.subtotal ?? 0;
  int get _jumlahItem => _dataKeranjang?.items.fold<int>(0, (t, i) => t + i.jumlah) ?? 0;

  void _lanjutKePengiriman() {
    if (_dataKeranjang == null) return;

    Navigator.push(
      context,
      ruteGeser(
        HalamanCheckoutAlurDua(
          dataKeranjang: _dataKeranjang!,
          selectedItemIds: widget.selectedItemIds,
          daftarKurir: _daftarKurir,
          daftarMetode: _daftarMetode,
        ),
      ),
    ).then((_) => _muatData());
  }

  void _pakaiKodePromo() {
    final kode = _kodePromoController.text.trim();
    if (kode.isEmpty) return;
    AppToast.tampilkan(
      context,
      pesan: 'Fitur kode promo segera hadir.',
      ikon: Icons.sell_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Checkout',
            onKembali: () => Navigator.pop(context),
          ),
          body: _bangunKonten(),
          bottomPanel: _keadaan == KeadaanMuat.berhasil ? _bangunPanelBawah() : null,
        );
      },
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    switch (_keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          children: [
            const WidgetStepperCheckout(langkahAktif: 1),
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(height: 26, width: 160, radius: AppRadius.pillAll),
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
          pesan: _pesanGalat.isNotEmpty ? _pesanGalat : 'Gagal memuat checkout.',
          onCobaLagi: _muatData,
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
              padding: EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: WidgetStepperCheckout(langkahAktif: 1),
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
                    Text('Review pesanan', style: AppText.h2.copyWith(fontSize: 20)),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'Tinjau pesanan dan ringkasan tas belanja Anda',
                      style: AppText.body,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s24),
            _bangunItemPesanan(masuk),
            _bangunVoucher(masuk),
            _bangunRingkasan(masuk),
            const SizedBox(height: AppSpace.s24),
          ],
        );
    }
  }

  // Item pesanan
  Widget _bangunItemPesanan(bool masuk) {
    final items = _dataKeranjang!.items;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulSection(
            judul: 'Item pesanan',
            aksi: '$_jumlahItem barang',
          ),
          const SizedBox(height: AppSpace.s12),
          for (var i = 0; i < items.length; i++) ...[
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerKartu * (i + 1),
              dari: const Offset(0, 20),
              child: _bangunKartuItem(items[i]),
            ),
            const SizedBox(height: AppSpace.s12),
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
      padding: const EdgeInsets.all(AppSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  'Warna: ${item.warna}  ·  Ukuran: ${item.ukuran}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: AppSpace.s8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Jumlah: ${item.jumlah}', style: AppText.caption),
                    Text(formatRupiah(item.subtotalItem), style: AppText.priceSmall),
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
          AppSpace.layar,
          AppSpace.s24,
          AppSpace.layar,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JudulSection(judul: 'Kode promosi'),
            const SizedBox(height: AppSpace.s12),
            SoftCard(
              padding: EdgeInsets.zero,
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: AppSpace.s16),
                    child: Icon(
                      Icons.sell_outlined,
                      size: 20,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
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
                          horizontal: AppSpace.s12,
                          vertical: AppSpace.s16,
                        ),
                      ),
                      onSubmitted: (_) => _pakaiKodePromo(),
                    ),
                  ),
                  PressableScale(
                    jenis: JenisTekan.chip,
                    onTap: _pakaiKodePromo,
                    semanticLabel: 'Pakai kode promo',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                        vertical: AppSpace.s12,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text('Pakai', style: AppText.title.copyWith(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
          AppSpace.layar,
          AppSpace.s24,
          AppSpace.layar,
          AppSpace.s8,
        ),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JudulSection(
                judul: 'Ringkasan pembayaran',
                aksi: '$_jumlahItem barang',
              ),
              const SizedBox(height: AppSpace.s12),
              _barisRingkasan('Subtotal produk', formatRupiah(_dataKeranjang!.subtotal)),
              const SizedBox(height: AppSpace.s8),
              _barisRingkasan('Biaya pengiriman', 'Dihitung di langkah berikutnya'),
              const SizedBox(height: AppSpace.s8),
              _barisRingkasan('Pajak (PPN 11%)', 'Sudah termasuk'),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total pembayaran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.copyWith(color: AppColors.onSurface),
                          ),
                          Text(
                            'Harga final termasuk asuransi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Flexible(
                      child: Text(
                        formatRupiah(_total),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.price,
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
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total tagihan', style: AppText.label),
                const SizedBox(height: 2),
                Text(
                  formatRupiah(_total),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.priceSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            flex: 2,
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
