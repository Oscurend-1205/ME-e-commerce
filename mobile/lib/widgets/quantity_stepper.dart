import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Kapsul `surfaceMuted`: tombol −, angka `title`, tombol + lingkaran
/// `primary` di ujung (§6). Angka berganti dengan slide vertikal (§8.5 no. 5).
class QuantityStepper extends StatelessWidget {
  final int nilai;
  final int maksimum;
  final ValueChanged<int> onUbah;
  final bool enabled;

  const QuantityStepper({
    super.key,
    required this.nilai,
    required this.maksimum,
    required this.onUbah,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final bisaKurang = enabled && nilai > 1;
    final bisaTambah = enabled && nilai < maksimum;

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TombolStepper(
            ikon: Icons.remove_rounded,
            tooltip: 'Kurangi',
            aktif: bisaKurang,
            onTap: () => onUbah(nilai - 1),
          ),
          SizedBox(
            width: 36,
            child: AnimatedSwitcher(
              duration: Motion.of(context).scaled(MotionDur.quick),
              transitionBuilder: (child, anim) {
                final masuk = CurvedAnimation(
                  parent: anim,
                  curve: MotionCurve.enter,
                );
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.6),
                    end: Offset.zero,
                  ).animate(masuk),
                  child: FadeTransition(opacity: masuk, child: child),
                );
              },
              child: Text(
                '$nilai',
                key: ValueKey<int>(nilai),
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
            ),
          ),
          PressableScale(
            jenis: JenisTekan.lingkaran,
            onTap: bisaTambah
                ? () {
                    HapticFeedback.lightImpact();
                    onUbah(nilai + 1);
                  }
                : null,
            semanticLabel: 'Tambah',
            child: Container(
              width: AppSize.smallButton,
              height: AppSize.smallButton,
              decoration: BoxDecoration(
                color: bisaTambah ? AppColors.primary : AppColors.divider,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add_rounded,
                size: 20,
                color: bisaTambah
                    ? AppColors.onPrimary
                    : AppColors.onSurfaceMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TombolStepper extends StatelessWidget {
  final IconData ikon;
  final String tooltip;
  final bool aktif;
  final VoidCallback? onTap;

  const _TombolStepper({
    required this.ikon,
    required this.tooltip,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        jenis: JenisTekan.lingkaran,
        onTap: onTap,
        semanticLabel: tooltip,
        child: SizedBox(
          width: AppSize.smallButton,
          height: AppSize.smallButton,
          child: Icon(
            ikon,
            size: 20,
            color: aktif ? AppColors.onSurface : AppColors.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}
