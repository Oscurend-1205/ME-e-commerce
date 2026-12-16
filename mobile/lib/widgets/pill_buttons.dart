import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';

/// Tombol CTA hitam, tinggi 58, radius 999 (§6). State [loading] menyusut
/// menjadi lingkaran 58×58 berisi spinner (§8.5 no. 1).
class PrimaryPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? ikonAkhir;
  final String? semanticLabel;

  const PrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.ikonAkhir,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final aktif = onPressed != null && !loading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final penuh = constraints.maxWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: loading ? 1 : 0),
          duration: motion.scaled(MotionDur.base),
          curve: MotionCurve.morph,
          builder: (context, t, _) {
            final lebar = penuh + (AppSize.cta - penuh) * t;
            return PressableScale(
              jenis: JenisTekan.cta,
              onTap: aktif ? onPressed : null,
              semanticLabel: semanticLabel ?? label,
              child: Container(
                width: lebar,
                height: AppSize.cta,
                decoration: BoxDecoration(
                  color: aktif || loading
                      ? AppColors.primary
                      : AppColors.surfaceMuted,
                  borderRadius: AppRadius.pillAll,
                  boxShadow: loading ? null : AppShadows.soft,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: (1 - t * 2).clamp(0.0, 1.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.title.copyWith(
                                color: aktif || loading
                                    ? AppColors.onPrimary
                                    : AppColors.onSurfaceMuted,
                              ),
                            ),
                          ),
                          if (ikonAkhir != null) ...[
                            const SizedBox(width: AppSpace.s8),
                            Icon(
                              ikonAkhir,
                              size: 18,
                              color: aktif || loading
                                  ? AppColors.onPrimary
                                  : AppColors.onSurfaceMuted,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: (t * 2 - 1).clamp(0.0, 1.0),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Tombol sekunder: latar `surfaceMuted`, teks `onSurface`, tanpa bayangan.
class SecondaryPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? ikon;
  final String? semanticLabel;

  /// Warna teks/ikon kustom (mis. danger untuk aksi destruktif).
  final Color? teksWarna;

  /// Bila diisi, tombol menjadi outline dengan border warna tersebut.
  final Color? borderWarna;

  const SecondaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.ikon,
    this.semanticLabel,
    this.teksWarna,
    this.borderWarna,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = onPressed != null;
    final warnaTeks = teksWarna ??
        (aktif ? AppColors.onSurface : AppColors.onSurfaceMuted);
    final outline = borderWarna != null;

    return PressableScale(
      jenis: JenisTekan.cta,
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Container(
        height: AppSize.cta,
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
          border: outline ? Border.all(color: borderWarna!) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (ikon != null) ...[
              Icon(ikon, size: 18, color: warnaTeks),
              const SizedBox(width: AppSpace.s8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title.copyWith(color: warnaTeks),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
