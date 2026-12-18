import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../enums.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/page_transitions.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/lencana_label_produk.dart';
import '../../../widgets/pemilih_varian.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/quantity_stepper.dart';
import '../../../widgets/soft_card.dart';
import '../../auth/presentation/halaman_login.dart';
import '../../keranjang/data/keranjang_repository_impl.dart';
import '../../keranjang/domain/usecases/tambah_ke_keranjang.dart';
import '../data/rincian_produk_repository_impl.dart';
import '../domain/aturan_rincian_produk.dart';
import '../domain/rincian_produk_repository.dart';
import '../domain/usecases/muat_rincian_produk.dart';
import 'rincian_produk_controller.dart';

/// Detail produk (design_mobile.md): header Navigasi, galeri foto radius 20,
/// varian + stepper kuantitas, panel aksi bawah dengan satu CTA hitam.
///
/// Momen gerak khas: foto utama crossfade + skala saat ganti thumbnail
/// (§8.5 no. 7), angka stepper slide vertikal (§8.5 no. 5), CTA morph jadi
/// spinner lalu centang (§8.5 no. 1).
class HalamanRincianProduk extends StatefulWidget {
  final int produkId;

  /// Sumber data rincian produk; bawaan = implementasi nyata (tes memakai fake).
  final RincianProdukRepository repositori;

  /// Use case tambah ke tas; bawaan memakai repositori keranjang nyata.
  final TambahKeKeranjang? tambahKeKeranjang;

  const HalamanRincianProduk({
    super.key,
    required this.produkId,
    this.repositori = const RincianProdukRepositoryImpl(),
    this.tambahKeKeranjang,
  });

  @override
  State<HalamanRincianProduk> createState() => _HalamanRincianProdukState();
}

class _HalamanRincianProdukState extends State<HalamanRincianProduk> {
  late final RincianProdukController _c = RincianProdukController(
    produkId: widget.produkId,
    muat: MuatRincianProduk(widget.repositori),
    tambah:
        widget.tambahKeKeranjang ??
        const TambahKeKeranjang(KeranjangRepositoryImpl()),
    sudahLogin: () => StatePengguna.isLoggedInNotifier.value,
    sinkronkanKeranjang: StatePengguna.sinkronkanKeranjang,
  );
  late final PageController _pageControllerFoto;

  /// Animasi masuk hanya sekali — tidak diulang saat kembali ke layar ini.
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _pageControllerFoto = PageController();
    _c.muat();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _pageControllerFoto.dispose();
    super.dispose();
  }

  Future<void> _tambahKeKeranjang() async {
    final hasil = await _c.tambahKeKeranjang();
    if (!mounted) return;

    switch (hasil.jenis) {
      case JenisHasilTambah.dibatalkan:
        return;
      case JenisHasilTambah.perluLogin:
        await _tampilkanDialogHarusLogin();
      case JenisHasilTambah.belumPilihVarian:
        AppToast.tampilkan(
          context,
          pesan: 'Silakan pilih varian ukuran dan warna terlebih dahulu.',
          ikon: Icons.info_outline_rounded,
        );
      case JenisHasilTambah.varianHabis:
        AppToast.tampilkan(
          context,
          pesan: 'Varian yang dipilih sedang habis.',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      case JenisHasilTambah.berhasil:
        HapticFeedback.lightImpact();
        AppToast.tampilkan(
          context,
          pesan: hasil.pesan,
          ikon: Icons.shopping_bag_outlined,
        );
      case JenisHasilTambah.gagal:
        AppToast.tampilkan(
          context,
          pesan: hasil.pesan,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
    }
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
                'Silakan masuk atau daftar akun terlebih dahulu untuk menambahkan produk ke tas belanja.',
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

  void _ubahJumlah(int baru) {
    final pesan = _c.ubahJumlah(baru);
    if (pesan != null) {
      AppToast.tampilkan(
        context,
        pesan: pesan,
        ikon: Icons.info_outline_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final produk = _c.produk;
        final bisaBeli = _c.bisaBeli;

        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: HeaderNavigasi(
            judul: produk?.nama ?? 'Detail produk',
            aksiKanan: ValueListenableBuilder<int>(
              valueListenable: StatePengguna.jumlahKeranjangNotifier,
              builder: (context, jumlah, _) => CircleIconButton(
                ikon: Icons.shopping_bag_outlined,
                tooltip: 'Tas belanja',
                onTap: () => NavigasiUniversal.keKeranjang(context),
                badge: jumlah > 0 ? LencanaHeader(jumlah: jumlah) : null,
              ),
            ),
            onKembali: () => NavigasiUniversal.kembali(context),
          ),
          body: _bangunKonten(),
          bottomPanel: _c.keadaan == KeadaanMuat.berhasil && produk != null
              ? _bangunPanelBawah(bisaBeli)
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
                height: 320,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.cardAll,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(
              height: 22,
              width: 200,
              radius: AppRadius.pillAll,
            ),
            const SizedBox(height: AppSpace.s8),
            AppSkeleton.kotak(
              height: 16,
              width: 120,
              radius: AppRadius.pillAll,
            ),
            const SizedBox(height: AppSpace.s8),
            AppSkeleton.kotak(
              height: 26,
              width: 140,
              radius: AppRadius.pillAll,
            ),
          ],
        );
      case KeadaanMuat.kosong:
        return AppEmptyState(
          ikon: Icons.search_off_rounded,
          judul: 'Produk tidak ditemukan',
          pesan: 'Produk telah dihapus atau tidak tersedia lagi.',
          labelAksi: 'Kembali',
          onAksi: () => Navigator.pop(context),
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          judul: _c.jenisGalat == JenisGalat.tidakAdaSambungan
              ? 'Tidak ada koneksi'
              : 'Terjadi kesalahan',
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat detail produk.',
          onCobaLagi: _c.muat,
        );
      case KeadaanMuat.berhasil:
        return _bangunDetail(masuk);
    }
  }

  Widget _bangunDetail(bool masuk) {
    final produk = _c.produk!;
    final daftarFoto = produk.daftarFotoUrl;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      children: [
        const SizedBox(height: AppSpace.s8),

        // Galeri foto — kotak surfaceMuted radius 20, rasio 3:4.
        FadeSlideIn(
          aktif: masuk,
          durasi: MotionDur.reveal,
          dari: const Offset(0, 24),
          skalaAwal: 1.02,
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: ClipRRect(
              borderRadius: AppRadius.cardAll,
              child: ColoredBox(
                color: AppColors.surfaceMuted,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      controller: _pageControllerFoto,
                      itemCount: daftarFoto.length,
                      onPageChanged: (idx) {
                        _c.setIndeksFoto(idx);
                      },
                      itemBuilder: (context, index) {
                        final urlFoto = daftarFoto[index];
                        return AnimatedSwitcher(
                          duration: Motion.of(context).scaled(MotionDur.quick),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 1.03,
                                end: 1,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey<String>(urlFoto),
                            child: FotoDummy.bangunGambar(
                              url: urlFoto,
                              fit: BoxFit.cover,
                              cacheWidth: 1080,
                              fallbackWidget: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      produk.kategori.toLowerCase() ==
                                              'aksesori'
                                          ? Icons.watch_outlined
                                          : Icons.checkroom_outlined,
                                      size: 80,
                                      color: AppColors.onSurfaceMuted,
                                    ),
                                    const SizedBox(height: AppSpace.s12),
                                    Text(
                                      produk.merek,
                                      style: AppText.caption.copyWith(
                                        letterSpacing: 3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // Indikator posisi foto
                    if (daftarFoto.length > 1)
                      Positioned(
                        top: AppSpace.s12,
                        right: AppSpace.s12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s8,
                            vertical: AppSpace.s4,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            '${_c.indeksFotoAktif + 1} / ${daftarFoto.length}',
                            style: AppText.label.copyWith(
                              color: AppColors.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Thumbnail selector (§8.5 no. 7): terpilih membesar + border.
        if (daftarFoto.length > 1) ...[
          const SizedBox(height: AppSpace.s12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(daftarFoto.length, (idx) {
              final isDipilih = idx == _c.indeksFotoAktif;
              return GestureDetector(
                onTap: () {
                  _pageControllerFoto.animateToPage(
                    idx,
                    duration: Motion.of(context).scaled(MotionDur.base),
                    curve: MotionCurve.glide,
                  );
                },
                child: AnimatedContainer(
                  duration: Motion.of(context).scaled(MotionDur.quick),
                  curve: MotionCurve.spring,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                  width: isDipilih ? 56 : 44,
                  height: isDipilih ? 70 : 56,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.thumbAll,
                    border: Border.all(
                      color: isDipilih ? AppColors.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: FotoDummy.bangunGambar(
                    url: daftarFoto[idx],
                    fit: BoxFit.cover,
                    cacheWidth: 200,
                  ),
                ),
              );
            }),
          ),
        ],

        const SizedBox(height: AppSpace.s24),

        // Merek & kategori
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul,
          dari: const Offset(0, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  produk.merek.isNotEmpty ? produk.merek : produk.kategori,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!produk.tersedia)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s8,
                    vertical: AppSpace.s4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    'Tidak tersedia',
                    style: AppText.label.copyWith(color: AppColors.danger),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: AppSpace.s8),

        // Nama produk — h1 editorial
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul * 2,
          dari: const Offset(0, 16),
          child: Text(
            produk.nama,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppText.h1.copyWith(fontSize: 26),
          ),
        ),

        const SizedBox(height: AppSpace.s12),

        // Harga — selalu style price (§3)
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul * 3,
          dari: const Offset(0, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (produk.hargaCoretValid != null)
                Text(
                  formatRupiah(produk.hargaCoretValid!),
                  style: AppText.caption.copyWith(
                    decoration: TextDecoration.lineThrough,
                    decorationColor: AppColors.onSurfaceMuted,
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      formatRupiah(produk.harga),
                      style: AppText.price,
                    ),
                  ),
                  if (produk.labelTampil.isNotEmpty) ...[
                    const SizedBox(width: AppSpace.s12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final l in produk.labelTampil)
                          LencanaLabelProduk(kode: l, lebar: 76),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpace.s24),

        // Bahan & deskripsi dalam SoftCard
        if (produk.bahan.isNotEmpty ||
            (produk.deskripsi != null && produk.deskripsi!.isNotEmpty)) ...[
          FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerJudul * 4,
            dari: const Offset(0, 20),
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (produk.bahan.isNotEmpty) ...[
                    Text('Bahan', style: AppText.label),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      produk.bahan,
                      style: AppText.body.copyWith(color: AppColors.onSurface),
                    ),
                  ],
                  if (produk.bahan.isNotEmpty &&
                      produk.deskripsi != null &&
                      produk.deskripsi!.isNotEmpty)
                    const SizedBox(height: AppSpace.s16),
                  if (produk.deskripsi != null &&
                      produk.deskripsi!.isNotEmpty) ...[
                    Text('Deskripsi', style: AppText.label),
                    const SizedBox(height: AppSpace.s4),
                    Text(produk.deskripsi!, style: AppText.body),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
        ],

        // Varian
        if (produk.varian != null && produk.varian!.isNotEmpty) ...[
          FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerJudul * 5,
            dari: const Offset(0, 20),
            child: PemilihVarian(
              daftarVarian: produk.varian!,
              varianTerpilih: _c.varianTerpilih,
              onPilih: _c.pilihVarian,
            ),
          ),
          const SizedBox(height: AppSpace.s24),
        ],

        // Kuantitas
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul * 6,
          dari: const Offset(0, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kuantitas', style: AppText.title),
              const SizedBox(height: AppSpace.s12),
              Row(
                children: [
                  QuantityStepper(
                    nilai: _c.jumlah,
                    maksimum: _c.varianTerpilih?.stok ?? produk.stok,
                    enabled: _c.bisaBeli,
                    onUbah: _ubahJumlah,
                  ),
                  const SizedBox(width: AppSpace.s16),
                  if (_c.varianTerpilih != null)
                    Flexible(
                      child: Text(
                        _c.varianTerpilih!.stok > 0
                            ? 'Sisa stok: ${_c.varianTerpilih!.stok}'
                            : 'Stok habis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: _c.varianTerpilih!.stok <= 3
                              ? AppColors.danger
                              : AppColors.onSurfaceMuted,
                          fontWeight: _c.varianTerpilih!.stok <= 3
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpace.s40),
      ],
    );
  }

  Widget _bangunPanelBawah(bool bisaBeli) {
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total', style: AppText.label),
                    const SizedBox(height: 2),
                    Text(
                      formatRupiah(
                        AturanRincianProduk.total(_c.produk, _c.jumlah),
                      ),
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
                child: _c.berhasilDitambahkan
                    ? _CentangSukses()
                    : PrimaryPillButton(
                        label: !bisaBeli ? 'Varian habis' : 'Tambah ke tas',
                        loading: _c.sedangMenambahkan,
                        onPressed: (_c.sedangMenambahkan || !bisaBeli)
                            ? null
                            : _tambahKeKeranjang,
                        ikonAkhir: Icons.shopping_bag_outlined,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Centang sukses singkat setelah tambah ke tas (§8.7).
class _CentangSukses extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.cta,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.pillAll,
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.onPrimary,
            size: 22,
          ),
          SizedBox(width: AppSpace.s8),
          Text('Masuk tas', style: TextStyle(color: AppColors.onPrimary)),
        ],
      ),
    );
  }
}
