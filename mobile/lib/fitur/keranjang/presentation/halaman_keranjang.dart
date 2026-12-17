import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../constants.dart';
import '../../../enums.dart';
import '../../../models/keranjang.dart';
import '../../../models/produk.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/page_transitions.dart';
import '../../../core/hasil.dart';
import '../data/keranjang_repository_impl.dart';
import '../domain/keranjang_repository.dart';
import '../domain/usecases/hapus_item_keranjang.dart';
import '../domain/usecases/muat_keranjang.dart';
import '../domain/usecases/tambah_ke_keranjang.dart';
import '../domain/usecases/ubah_jumlah_item.dart';
import '../domain/usecases/ubah_varian_item.dart';
import 'keranjang_controller.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/dialog_konfirmasi.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/modal_pilih_varian.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/product_card.dart';
import '../../../widgets/quantity_stepper.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/transisi_geser.dart';
import '../../checkout/presentation/halaman_checkout_alur_satu.dart';
import '../../auth/presentation/halaman_login.dart';
import '../../rincian_produk/presentation/halaman_rincian_produk.dart';

/// Tas belanja (design_mobile.md): header Navigasi, progress bebas ongkir,
/// item card SoftCard + QuantityStepper, cross-sell, ringkasan, panel aksi
/// bawah dengan satu CTA checkout.
class HalamanKeranjang extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final KeranjangRepository repositori;

  const HalamanKeranjang({
    super.key,
    this.repositori = const KeranjangRepositoryImpl(),
  });

  @override
  State<HalamanKeranjang> createState() => _HalamanKeranjangState();
}

/// Penanda item tas yang belum terkirim ke server karena perangkat offline.
class _CatatanTertunda extends StatelessWidget {
  const _CatatanTertunda();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.schedule_rounded,
          size: 14,
          color: AppColors.onSurfaceMuted,
        ),
        const SizedBox(width: AppSpace.s4),
        Flexible(
          child: Text(
            'Tertunda, menunggu kembali online',
            style: AppText.caption.copyWith(
              color: AppColors.onSurfaceMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }
}

class _HalamanKeranjangState extends State<HalamanKeranjang> {
  late final KeranjangController _c = KeranjangController(
    muat: MuatKeranjang(widget.repositori),
    ubahJumlah: UbahJumlahItem(widget.repositori),
    ubahVarian: UbahVarianItem(widget.repositori),
    hapus: HapusItemKeranjang(widget.repositori),
    tambah: TambahKeKeranjang(widget.repositori),
    sudahLogin: () => StatePengguna.isLoggedInNotifier.value,
    onJumlahTas: StatePengguna.perbaruiJumlahKeranjang,
    onIsiBerubah: StatePengguna.triggerRefreshKatalog,
  );

  /// Animasi masuk hanya sekali.
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.muat();
    // Antrean offline selesai terkirim -> muat ulang isi tas tanpa skeleton.
    StatePengguna.versiKeranjangNotifier.addListener(_c.muat);
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    StatePengguna.versiKeranjangNotifier.removeListener(_c.muat);
    _c.dispose();
    super.dispose();
  }

  void _toastGalat(String pesan) => AppToast.tampilkan(
    context,
    pesan: pesan,
    ikon: Icons.error_outline_rounded,
    warnaIkon: AppColors.danger,
  );

  Future<void> _ubahJumlah(ItemKeranjang item, int jumlahBaru) async {
    final hasil = await _c.ubahJumlah(item, jumlahBaru);
    if (!mounted) return;
    if (hasil case Gagal(:final pesan)) _toastGalat(pesan);
  }

  /// Ubah varian (ukuran, warna, jumlah) item yang ada di keranjang.
  Future<void> _ubahVarianItem(ItemKeranjang item) async {
    await ModalPilihVarian.tampilkanUbah(
      context,
      item: item,
      onKonfirmasi: (varianBaru, jumlahBaru) async {
        final hasil = await _c.ubahVarian(
          item,
          varianId: varianBaru.id,
          jumlah: jumlahBaru,
        );
        if (!mounted) return false;

        if (hasil is Sukses<void>) {
          AppToast.tampilkan(
            context,
            pesan:
                '${item.namaProduk} diubah ke ${varianBaru.ukuran} - ${varianBaru.warna} (x$jumlahBaru).',
          );
          return true;
        }
        _toastGalat((hasil as Gagal<void>).pesan);
        return false;
      },
    );
  }

  Future<void> _hapusItem(ItemKeranjang item) async {
    final konfirmasi = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus item',
      pesan:
          'Apakah Anda yakin ingin menghapus "${item.namaProduk}" (${item.ukuran}, ${item.warna}) dari tas belanja?',
      teksKonfirmasi: 'Hapus',
      warnaKonfirmasi: AppColors.danger,
    );
    if (!konfirmasi || !mounted) return;

    final hasil = await _c.hapus(item);
    if (!mounted) return;
    switch (hasil) {
      case Sukses():
        AppToast.tampilkan(
          context,
          pesan: hasil.denganCatatanTertunda('Item dihapus dari tas belanja.'),
        );
      case Gagal(:final pesan):
        _toastGalat(pesan);
    }
  }

  Future<void> _kosongkanKeranjang() async {
    final items = _c.data?.items;
    if (items == null || items.isEmpty) return;

    final konfirmasi = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Kosongkan tas belanja',
      pesan: 'Apakah Anda yakin ingin menghapus semua item dari tas belanja?',
      teksKonfirmasi: 'Kosongkan',
      warnaKonfirmasi: AppColors.danger,
    );
    if (!konfirmasi || !mounted) return;
    await _c.kosongkan();
  }

  Future<void> _pindahKeWishlist(ItemKeranjang item) async {
    StatePengguna.tambahWishlist(item.produkId);

    final hasil = await _c.hapus(item, optimistik: false);
    if (!mounted) return;
    switch (hasil) {
      case Sukses():
        AppToast.tampilkan(
          context,
          pesan: '${item.namaProduk} dipindahkan ke favorit.',
          ikon: Icons.favorite_rounded,
          warnaIkon: AppColors.danger,
        );
      case Gagal(:final pesan):
        _toastGalat(pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: HeaderNavigasi(
            judul: 'Tas belanja',
            aksiKanan: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIconButton(
                  ikon: Icons.search_rounded,
                  tooltip: 'Cari',
                  onTap: () => NavigasiUniversal.kePencarian(context),
                ),
                const SizedBox(width: AppSpace.s8),
                _TombolFavorit(),
              ],
            ),
            onKembali: () => NavigasiUniversal.kembali(context),
          ),
          body: _bangunKonten(),
          bottomPanel:
              (_c.keadaan == KeadaanMuat.berhasil ||
                      _c.keadaan == KeadaanMuat.kosong) &&
                  _c.data != null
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          children: [
            AppSkeleton(
              child: Container(
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            for (var i = 0; i < 3; i++) ...[
              AppSkeleton(
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.cardAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
            ],
          ],
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat tas belanja.',
          onCobaLagi: _c.muat,
        );
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        return _bangunDaftar(masuk);
    }
  }

  Widget _bangunDaftar(bool masuk) {
    final items = _c.data?.items ?? [];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      children: [
        // Judul + kosongkan
        FadeSlideIn(
          aktif: masuk,
          dari: const Offset(0, 16),
          child: Row(
            children: [
              Text('Tas belanja', style: AppText.h2.copyWith(fontSize: 20)),
              const SizedBox(width: AppSpace.s8),
              Text('(${items.length})', style: AppText.caption),
              const Spacer(),
              if (items.isNotEmpty)
                PressableText(
                  label: 'Kosongkan',
                  ikon: Icons.delete_sweep_outlined,
                  onTap: _kosongkanKeranjang,
                ),
            ],
          ),
        ),

        const SizedBox(height: AppSpace.s16),

        // Progress bebas ongkir
        if (_c.subtotal > 0 || items.isNotEmpty) ...[
          _bangunBebasOngkir(masuk),
          const SizedBox(height: AppSpace.s16),
        ],

        if (items.isNotEmpty) ...[
          // Pilih semua
          FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerJudul,
            dari: const Offset(0, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _c.semuaItemTerpilih,
                    onChanged: (_) => _c.ubahPilihanSemua(),
                    activeColor: AppColors.primary,
                    checkColor: AppColors.onPrimary,
                    side: const BorderSide(color: AppColors.onSurfaceMuted),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                GestureDetector(
                  onTap: _c.ubahPilihanSemua,
                  child: Text(
                    'Pilih semua (${_c.itemDapatDipilih.length})',
                    style: AppText.title.copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s12),

          // Daftar item
          for (var i = 0; i < items.length; i++) ...[
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerKartu * (i + 1),
              dari: const Offset(0, 20),
              child: _bangunKartuItem(items[i]),
            ),
            const SizedBox(height: AppSpace.s12),
          ],
        ] else
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 16),
            child: AppEmptyState(
              ikon: Icons.shopping_bag_outlined,
              judul: 'Tas masih kosong',
              pesan: 'Belum ada produk di tas belanja Anda.',
              labelAksi: 'Belanja sekarang',
              onAksi: () => NavigasiUniversal.keBeranda(context),
            ),
          ),

        // Cross-sell
        if (_c.rekomendasi.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 24),
            child: JudulSection(
              judul: 'Sempurnakan tampilan',
              aksi: 'Lihat semua',
              onAksi: () => NavigasiUniversal.keBeranda(context),
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              itemCount: _c.rekomendasi.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s12),
              itemBuilder: (context, index) {
                final produk = _c.rekomendasi[index];
                return SizedBox(
                  width: 160,
                  child: ProductCard(
                    produk: produk,
                    favorit: StatePengguna.isWishlist(produk.id),
                    onTap: () {
                      Navigator.push(
                        context,
                        ruteGeser(HalamanRincianProduk(produkId: produk.id)),
                      ).then((_) => _c.muat());
                    },
                    onFavorit: () => StatePengguna.toggleWishlist(produk.id),
                    onTambah: () => _tambahRekomendasiKeKeranjang(produk),
                  ),
                );
              },
            ),
          ),
        ],

        // Ringkasan pesanan
        if (items.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 20),
            child: _bangunRingkasan(),
          ),
        ],

        const SizedBox(height: AppSpace.s24),
      ],
    );
  }

  Widget _bangunBebasOngkir(bool masuk) {
    const int batasBebasOngkir = 1500000;
    final int subtotalSaatIni = _c.subtotal;
    final int kekurangan = batasBebasOngkir - subtotalSaatIni;
    final double progress = (subtotalSaatIni / batasBebasOngkir).clamp(
      0.0,
      1.0,
    );
    final bool tercapai = kekurangan <= 0;

    return FadeSlideIn(
      aktif: masuk,
      delay: MotionDur.staggerJudul,
      dari: const Offset(0, 16),
      child: SoftCard(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 20,
                  color: AppColors.onSurface,
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text('Bebas ongkir kilat', style: AppText.title),
                ),
                Text(
                  tercapai ? '100%' : '${(progress * 100).toInt()}%',
                  style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              tercapai
                  ? 'Pesanan Anda memenuhi syarat kurir prioritas tanpa biaya.'
                  : 'Tambah ${formatRupiah(kekurangan)} lagi untuk bebas ongkir.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: tercapai ? AppColors.success : AppColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.surfaceMuted,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bangunKartuItem(ItemKeranjang item) {
    final terpilih = _c.itemTerpilihIds.contains(item.id);

    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 360;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s4),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: terpilih,
                        onChanged: (_c.sedangMemperbarui || item.tertunda)
                            ? null
                            : (v) => _c.ubahPilihanItem(item, v ?? false),
                        activeColor: AppColors.primary,
                        checkColor: AppColors.onPrimary,
                        side: const BorderSide(color: AppColors.onSurfaceMuted),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),

                  // Foto produk tetap memiliki ukuran konsisten di mobile.
                  ClipRRect(
                    borderRadius: AppRadius.thumbAll,
                    child: Container(
                      width: compact ? 68 : 76,
                      height: compact ? 88 : 96,
                      color: AppColors.surfaceMuted,
                      child: FotoDummy.bangunGambar(
                        url: item.gambar != null && item.gambar!.isNotEmpty
                            ? Konstan.urlAbsolut(
                                item.gambar!.startsWith('http')
                                    ? item.gambar!
                                    : '${Konstan.storageUrl}/${item.gambar}',
                              )
                            : '${Konstan.storageUrl}/${item.produkId}.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),

                  // Informasi produk dibuat bertumpuk agar tidak overflow.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.namaProduk,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title,
                        ),
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          '${item.warna} · Ukuran ${item.ukuran}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption,
                        ),
                        if (item.tertunda) ...[
                          const SizedBox(height: AppSpace.s8),
                          const _CatatanTertunda(),
                        ],
                        const SizedBox(height: AppSpace.s8),
                        Wrap(
                          spacing: AppSpace.s8,
                          runSpacing: AppSpace.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!item.tertunda)
                              PressableText(
                                label: 'Ubah varian',
                                onTap: () => _ubahVarianItem(item),
                              ),
                            PressableText(
                              label: 'Hapus',
                              ikon: Icons.delete_outline_rounded,
                              onTap: () => _hapusItem(item),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),

              // Harga dan pengatur jumlah dapat turun ke baris berikutnya.
              Padding(
                padding: EdgeInsets.only(left: compact ? 32 : 32),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    Text(
                      formatRupiah(item.hargaSatuan),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.priceSmall,
                    ),
                    QuantityStepper(
                      nilai: item.jumlah,
                      maksimum: 99,
                      onUbah: (v) => _ubahJumlah(item, v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s8),

              Align(
                alignment: Alignment.centerRight,
                child: PressableText(
                  label: 'Pindah ke favorit',
                  ikon: Icons.favorite_border_rounded,
                  onTap: () => _pindahKeWishlist(item),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bangunRingkasan() {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ringkasan pesanan', style: AppText.title),
          const SizedBox(height: AppSpace.s12),
          _barisRingkasan(
            'Subtotal ($_c.jumlahItem item)',
            formatRupiah(_c.subtotal),
          ),
          const SizedBox(height: AppSpace.s8),
          _barisRingkasan('Ongkir', 'Dihitung saat checkout'),
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadius.cardAll,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s12,
              runSpacing: AppSpace.s8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subtotal item terpilih',
                      style: AppText.label.copyWith(color: AppColors.onSurface),
                    ),
                    Text(
                      'Ongkir dihitung setelah memilih kurir',
                      style: AppText.caption,
                    ),
                  ],
                ),
                Text(
                  formatRupiah(_c.subtotal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.price,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisRingkasan(String label, String nilai) {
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
    final adaItem = _c.itemTerpilihIds.isNotEmpty;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Subtotal', style: AppText.label),
                const SizedBox(height: 2),
                Text(
                  formatRupiah(_c.subtotal),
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
              label: 'Checkout ($_c.jumlahItem)',
              ikonAkhir: Icons.arrow_forward_rounded,
              onPressed: adaItem ? _lanjutCheckout : null,
            ),
          ),
        ],
      ),
    );
  }

  void _lanjutCheckout() {
    if (!StatePengguna.isLoggedInNotifier.value) {
      _tampilkanDialogHarusLogin();
      return;
    }
    Navigator.push(
      context,
      ruteGeser(
        HalamanCheckoutAlurSatu(selectedItemIds: _c.itemTerpilihIds.toList()),
      ),
    ).then((_) => _c.muat());
  }

  Future<void> _tambahRekomendasiKeKeranjang(Produk produk) async {
    final detail = await _c.ambilProdukLengkap(produk.id);
    if (!mounted || detail is! Sukses<Produk>) return;

    final produkLengkap = detail.data;
    final varianList = produkLengkap.varian ?? const <Varian>[];

    if (varianList.isEmpty) {
      final hasil = await _c.tambah(produkId: produkLengkap.id);
      if (!mounted) return;
      switch (hasil) {
        case Sukses():
          AppToast.tampilkan(
            context,
            pesan: hasil.denganCatatanTertunda(
              '${produk.nama} masuk ke tas belanja.',
            ),
          );
        case Gagal(:final pesan):
          _toastGalat(pesan);
      }
      return;
    }

    await ModalPilihVarian.tampilkanTambah(
      context,
      produk: produkLengkap,
      onKonfirmasi: (varian, jumlah) async {
        final hasil = await _c.tambah(
          produkId: produkLengkap.id,
          varianId: varian.id,
          jumlah: jumlah,
        );
        if (!mounted) return false;

        switch (hasil) {
          case Sukses():
            AppToast.tampilkan(
              context,
              pesan: hasil.denganCatatanTertunda(
                '${produk.nama} (${varian.ukuran}, ${varian.warna}) x$jumlah masuk ke tas.',
              ),
            );
            return true;
          case Gagal(:final pesan):
            _toastGalat(pesan);
            return false;
        }
      },
    );
  }

  Future<void> _tampilkanDialogHarusLogin() async {
    final lanjut = await showDialog<bool>(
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
                'Masuk diperlukan',
                style: AppText.h2.copyWith(fontSize: 18),
              ),
              const SizedBox(height: AppSpace.s12),
              Text(
                'Silakan masuk atau daftar akun terlebih dahulu untuk melanjutkan checkout.',
                style: AppText.body,
              ),
              const SizedBox(height: AppSpace.s24),
              PrimaryPillButton(
                label: 'Masuk',
                onPressed: () => Navigator.pop(ctx, true),
              ),
              const SizedBox(height: AppSpace.s8),
              SecondaryPillButton(
                label: 'Nanti',
                onPressed: () => Navigator.pop(ctx, false),
              ),
            ],
          ),
        ),
      ),
    );

    if (lanjut == true && mounted) {
      Navigator.push(context, fadeThroughRoute(const HalamanLogin()));
    }
  }
}

/// Tombol teks kecil dengan ikon untuk aksi sekunder di kartu item.
class PressableText extends StatelessWidget {
  final String label;
  final IconData? ikon;
  final VoidCallback onTap;

  const PressableText({
    super.key,
    required this.label,
    required this.onTap,
    this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ikon != null) ...[
              Icon(ikon, size: 16, color: AppColors.onSurfaceMuted),
              const SizedBox(width: AppSpace.s4),
            ],
            Text(
              label,
              style: AppText.caption.copyWith(
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol lingkaran favorit di header keranjang.
class _TombolFavorit extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<int>>(
      valueListenable: StatePengguna.wishlistNotifier,
      builder: (context, wishlist, _) {
        final ada = wishlist.isNotEmpty;
        return CircleIconButton(
          ikon: ada ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          tooltip: 'Favorit',
          onTap: () {
            AppToast.tampilkan(
              context,
              pesan: ada
                  ? '${wishlist.length} item tersimpan di favorit.'
                  : 'Favorit masih kosong.',
              ikon: ada
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              warnaIkon: ada ? AppColors.danger : AppColors.onSurface,
            );
          },
        );
      },
    );
  }
}
