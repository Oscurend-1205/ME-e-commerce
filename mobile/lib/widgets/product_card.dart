import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/produk.dart';
import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'foto_dummy.dart';
import 'lencana_label_produk.dart';
import 'format_rupiah.dart';

/// Kartu produk (design_mobile.md §6): kotak gambar `surfaceMuted` radius 20
/// rasio 1:1.2, hati kanan-atas, nama, merek, harga, dan tombol + lingkaran.
class ProductCard extends StatelessWidget {
  final Produk produk;
  final bool favorit;
  final VoidCallback onTap;
  final VoidCallback onFavorit;
  final VoidCallback onTambah;

  const ProductCard({
    super.key,
    required this.produk,
    required this.favorit,
    required this.onTap,
    required this.onFavorit,
    required this.onTambah,
  });

  bool get _habis => !produk.tersedia || produk.stok <= 0;

  @override
  Widget build(BuildContext context) {
    // Tinggi kartu ditentukan induknya (rail/grid), jadi pembesaran font sistem
    // dibatasi agar teks nama/harga tidak menggusur foto sampai meluap.
    final skala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: skala),
      child: PressableScale(
        jenis: JenisTekan.kartu,
        onTap: onTap,
        semanticLabel: produk.nama,
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: AppColors.divider),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.cardAll,
                      child: ColoredBox(
                        color: AppColors.surfaceMuted,
                        child: FotoDummy.bangunGambar(
                          url: produk.fotoUrl,
                          fit: BoxFit.cover,
                          cacheWidth: 480,
                          fallbackWidget: const Icon(
                            Icons.checkroom_outlined,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ),
                    if (_habis)
                      Positioned(
                        left: AppSpace.s8,
                        top: AppSpace.s8,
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
                            'Habis',
                            style: AppText.label.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: AppSpace.s8,
                      top: AppSpace.s8,
                      child: HeartButton(aktif: favorit, onTap: onFavorit),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          produk.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          produk.merek.isNotEmpty
                              ? produk.merek
                              : produk.kategori,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption,
                        ),
                        const SizedBox(height: AppSpace.s4),
                        if (produk.hargaCoretValid != null)
                          Text(
                            formatRupiah(produk.hargaCoretValid!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppColors.onSurfaceMuted,
                            ),
                          ),
                        Text(
                          formatRupiah(produk.harga),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.priceSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Terjual ${(produk.id * 7 + 3) % 50 + 1}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  // Logo label di kanan bawah kartu; lebar tetap kecil agar harga tetap muat.
                  if (produk.labelTampil.isNotEmpty) ...[
                    const SizedBox(width: AppSpace.s4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < produk.labelTampil.length; i++) ...[
                          if (i > 0) const SizedBox(height: 4),
                          LencanaLabelProduk(kode: produk.labelTampil[i]),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol hati dengan momen Celebrate (design_mobile.md §8.5 no. 4 & §8.7):
/// outline → terisi lewat crossfade, scale 1 → 1.35 → 1 (pop), dan cincin
/// tipis yang menyebar keluar (radius 0 → 28, opacity 0.5 → 0).
class HeartButton extends StatefulWidget {
  final bool aktif;
  final VoidCallback onTap;

  const HeartButton({super.key, required this.aktif, required this.onTap});

  @override
  State<HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<HeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: MotionDur.celebrate,
  );

  late final Animation<double> _skala = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1.35,
      ).chain(CurveTween(curve: MotionCurve.enter)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.35,
        end: 1,
      ).chain(CurveTween(curve: MotionCurve.pop)),
      weight: 70,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant HeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.aktif && !oldWidget.aktif) {
      _c.duration = Motion.of(context).scaled(MotionDur.celebrate);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: widget.aktif,
      label: widget.aktif ? 'Hapus dari favorit' : 'Tambah ke favorit',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: SizedBox(
          width: AppSize.smallButton,
          height: AppSize.smallButton,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              return CustomPaint(
                painter: _CincinPainter(_c.value),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.soft,
                  ),
                  child: Transform.scale(
                    scale: _skala.value,
                    child: AnimatedSwitcher(
                      duration: Motion.of(context).scaled(MotionDur.quick),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: Icon(
                        widget.aktif
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey<bool>(widget.aktif),
                        size: 18,
                        color: widget.aktif
                            ? AppColors.danger
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CincinPainter extends CustomPainter {
  final double t;

  _CincinPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final p = MotionCurve.enter.transform(t);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.danger.withValues(alpha: 0.5 * (1 - p));
    canvas.drawCircle(size.center(Offset.zero), size.width / 2 + 10 * p, paint);
  }

  @override
  bool shouldRepaint(covariant _CincinPainter old) => old.t != t;
}
