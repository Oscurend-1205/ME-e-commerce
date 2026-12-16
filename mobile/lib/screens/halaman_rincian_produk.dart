import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../enums.dart';
import '../models/produk.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/page_transitions.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/komponen_header.dart';
import '../widgets/pemilih_varian.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/quantity_stepper.dart';
import '../widgets/soft_card.dart';
import 'halaman_login.dart';

/// Detail produk (design_mobile.md): header Navigasi, galeri foto radius 20,
/// varian + stepper kuantitas, panel aksi bawah dengan satu CTA hitam.
///
/// Momen gerak khas: foto utama crossfade + skala saat ganti thumbnail
/// (§8.5 no. 7), angka stepper slide vertikal (§8.5 no. 5), CTA morph jadi
/// spinner lalu centang (§8.5 no. 1).
class HalamanRincianProduk extends StatefulWidget {
  final int produkId;

  const HalamanRincianProduk({super.key, required this.produkId});

  @override
  State<HalamanRincianProduk> createState() => _HalamanRincianProdukState();
}

class _HalamanRincianProdukState extends State<HalamanRincianProduk> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  JenisGalat _jenisGalat = JenisGalat.tidakDiketahui;
  String _pesanGalat = '';

  Produk? _produk;
  Varian? _varianTerpilih;
  int _jumlah = 1;
  bool _sedangMenambahkan = false;
  bool _berhasilDitambahkan = false;
  int _indeksFotoAktif = 0;
  late final PageController _pageControllerFoto;

  /// Animasi masuk hanya sekali — tidak diulang saat kembali ke layar ini.
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _pageControllerFoto = PageController();
    _muatRincianProduk();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _pageControllerFoto.dispose();
    super.dispose();
  }

  Future<void> _muatRincianProduk() async {
    _tampilan.perbarui(() {
      _keadaan = KeadaanMuat.memuat;
      _varianTerpilih = null;
      _jumlah = 1;
      _indeksFotoAktif = 0;
      _berhasilDitambahkan = false;
    });

    final respon = await LayananApi.ambilRincianProduk(widget.produkId);

    if (!mounted) return;

    if (respon.berhasil && respon.data != null) {
      final p = Produk.fromJson(respon.data as Map<String, dynamic>);
      _tampilan.perbarui(() {
        _produk = p;
        _keadaan = KeadaanMuat.berhasil;

        // Auto pilih varian pertama yang ada stoknya jika tersedia
        if (p.varian != null && p.varian!.isNotEmpty) {
          final varianTersedia = p.varian!.where((v) => v.stok > 0);
          if (varianTersedia.isNotEmpty) {
            _varianTerpilih = varianTersedia.first;
          } else {
            _varianTerpilih = p.varian!.first;
          }
        }
      });
    } else {
      _tampilan.perbarui(() {
        _keadaan = respon.code == '404'
            ? KeadaanMuat.kosong
            : KeadaanMuat.galat;
        _jenisGalat = tentukanJenisGalat(respon.code);
        _pesanGalat = respon.message;
      });
    }
  }

  Future<void> _tambahKeKeranjang() async {
    // Gate autentikasi: guest harus login dulu sebelum belanja
    if (!StatePengguna.isLoggedInNotifier.value) {
      await _tampilkanDialogHarusLogin();
      return;
    }

    if (_produk == null || _varianTerpilih == null) {
      AppToast.tampilkan(
        context,
        pesan: 'Silakan pilih varian ukuran dan warna terlebih dahulu.',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }

    if (_varianTerpilih!.stok <= 0) {
      AppToast.tampilkan(
        context,
        pesan: 'Varian yang dipilih sedang habis.',
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
      );
      return;
    }

    _tampilan.perbarui(() {
      _sedangMenambahkan = true;
      _berhasilDitambahkan = false;
    });

    final respon = await LayananApi.tambahKeKeranjang(
      produkId: _produk!.id,
      varianId: _varianTerpilih!.id,
      jumlah: _jumlah,
    );

    if (!mounted) return;

    if (respon.berhasil) {
      HapticFeedback.lightImpact();
      StatePengguna.sinkronkanKeranjang();
      StatePengguna.triggerRefreshKatalog();

      // Momen Celebrate: CTA morph → centang sejenak, lalu reset.
      _tampilan.perbarui(() {
        _sedangMenambahkan = false;
        _berhasilDitambahkan = true;
      });
      Future.delayed(MotionDur.celebrate, () {
        if (mounted) {
          _tampilan.perbarui(() => _berhasilDitambahkan = false);
        }
      });

      AppToast.tampilkan(
        context,
        pesan:
            '${_produk!.nama} (${_varianTerpilih!.ukuran}, ${_varianTerpilih!.warna}) masuk ke tas.',
        ikon: Icons.shopping_bag_outlined,
      );
      _muatRincianProduk();
    } else {
      _tampilan.perbarui(() {
        _sedangMenambahkan = false;
      });
      AppToast.tampilkan(
        context,
        pesan: respon.message,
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
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.panelAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Masuk diperlukan', style: AppText.h2.copyWith(fontSize: 18)),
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
      Navigator.push(
        context,
        fadeThroughRoute(const HalamanLogin()),
      );
    }
  }

  void _pilihVarian(Varian? varian) {
    _tampilan.perbarui(() {
      _varianTerpilih = varian;
      _jumlah = 1;
    });
  }

  void _ubahJumlah(int baru) {
    final maxStok = _varianTerpilih?.stok ?? _produk?.stok ?? 99;
    if (baru < 1) return;
    if (baru > maxStok) {
      AppToast.tampilkan(
        context,
        pesan: 'Jumlah maksimal sesuai stok varian ($maxStok).',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }
    _tampilan.perbarui(() => _jumlah = baru);
  }

  bool get _bisaBeli {
    final produk = _produk;
    return produk != null &&
        produk.tersedia &&
        _varianTerpilih != null &&
        _varianTerpilih!.stok > 0;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final produk = _produk;
        final bisaBeli = produk != null &&
            produk.tersedia &&
            _varianTerpilih != null &&
            _varianTerpilih!.stok > 0;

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
                badge: jumlah > 0
                    ? Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: const BoxDecoration(
                          color: AppColors.info,
                          borderRadius: AppRadius.pillAll,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          jumlah > 99 ? '99+' : '$jumlah',
                          style: AppText.label.copyWith(
                            color: AppColors.onPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
            onKembali: () => NavigasiUniversal.kembali(context),
          ),
          body: _bangunKonten(),
          bottomPanel: _keadaan == KeadaanMuat.berhasil && produk != null
              ? _bangunPanelBawah(bisaBeli)
              : null,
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
            AppSkeleton.kotak(height: 22, width: 200, radius: AppRadius.pillAll),
            const SizedBox(height: AppSpace.s8),
            AppSkeleton.kotak(height: 16, width: 120, radius: AppRadius.pillAll),
            const SizedBox(height: AppSpace.s8),
            AppSkeleton.kotak(height: 26, width: 140, radius: AppRadius.pillAll),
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
          judul: _jenisGalat == JenisGalat.tidakAdaSambungan
              ? 'Tidak ada koneksi'
              : 'Terjadi kesalahan',
          pesan: _pesanGalat.isNotEmpty
              ? _pesanGalat
              : 'Gagal memuat detail produk.',
          onCobaLagi: _muatRincianProduk,
        );
      case KeadaanMuat.berhasil:
        return _bangunDetail(masuk);
    }
  }

  Widget _bangunDetail(bool masuk) {
    final produk = _produk!;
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
                        _tampilan.perbarui(() => _indeksFotoAktif = idx);
                      },
                      itemBuilder: (context, index) {
                        final urlFoto = daftarFoto[index];
                        return AnimatedSwitcher(
                          duration: Motion.of(context).scaled(MotionDur.quick),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 1.03, end: 1)
                                  .animate(anim),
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
                                    produk.kategori.toLowerCase() == 'aksesori'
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
                            '${_indeksFotoAktif + 1} / ${daftarFoto.length}',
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
              final isDipilih = idx == _indeksFotoAktif;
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
                      color: isDipilih
                          ? AppColors.primary
                          : Colors.transparent,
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
          child: Text(formatRupiah(produk.harga), style: AppText.price),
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
                    Text(
                      produk.deskripsi!,
                      style: AppText.body,
                    ),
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
              varianTerpilih: _varianTerpilih,
              onPilih: _pilihVarian,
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
                    nilai: _jumlah,
                    maksimum: _varianTerpilih?.stok ?? produk.stok,
                    enabled: _bisaBeli,
                    onUbah: _ubahJumlah,
                  ),
                  const SizedBox(width: AppSpace.s16),
                  if (_varianTerpilih != null)
                    Flexible(
                      child: Text(
                        _varianTerpilih!.stok > 0
                            ? 'Sisa stok: ${_varianTerpilih!.stok}'
                            : 'Stok habis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: _varianTerpilih!.stok <= 3
                              ? AppColors.danger
                              : AppColors.onSurfaceMuted,
                          fontWeight: _varianTerpilih!.stok <= 3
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
                      formatRupiah((_produk?.harga ?? 0) * _jumlah),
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
                child: _berhasilDitambahkan
                    ? _CentangSukses()
                    : PrimaryPillButton(
                        label: !bisaBeli
                            ? 'Varian habis'
                            : 'Tambah ke tas',
                        loading: _sedangMenambahkan,
                        onPressed:
                            (_sedangMenambahkan || !bisaBeli) ? null : _tambahKeKeranjang,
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
          Icon(Icons.check_circle_rounded, color: AppColors.onPrimary, size: 22),
          SizedBox(width: AppSpace.s8),
          Text('Masuk tas', style: TextStyle(color: AppColors.onPrimary)),
        ],
      ),
    );
  }
}
