import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Stepper checkout dengan indikator langkah yang bergerak (design_mobile.md
/// §8.6). [langkahAktif] = 1 untuk TAS, 2 untuk KIRIM, 3 untuk BAYAR.
class WidgetStepperCheckout extends StatelessWidget {
  final int langkahAktif;

  const WidgetStepperCheckout({super.key, required this.langkahAktif});

  @override
  Widget build(BuildContext context) {
    const labels = ['Tas', 'Kirim', 'Bayar'];
    const circleSize = 28.0;
    final motion = Motion.of(context);
    final durasi = motion.scaled(MotionDur.base);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Garis penghubung dengan indikator yang ikut bergerak
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: circleSize / 2),
                child: Row(
                  children: [
                    Expanded(
                      child: _GarisPenghubung(
                        aktif: langkahAktif >= 2,
                        durasi: durasi,
                      ),
                    ),
                    const SizedBox(width: circleSize),
                    Expanded(
                      child: _GarisPenghubung(
                        aktif: langkahAktif >= 3,
                        durasi: durasi,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(3, (i) {
                  final nomor = i + 1;
                  final tercapai = langkahAktif >= nomor;
                  return Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tercapai ? AppColors.primary : AppColors.surface,
                      border: Border.all(
                        color: tercapai ? AppColors.primary : AppColors.divider,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: langkahAktif > nomor
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.onPrimary,
                          )
                        : Text(
                            '$nomor',
                            style: AppText.label.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tercapai
                                  ? AppColors.onPrimary
                                  : AppColors.onSurfaceMuted,
                            ),
                          ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (i) {
              final nomor = i + 1;
              final aktif = langkahAktif == nomor;
              final selesai = langkahAktif > nomor;
              return SizedBox(
                width: circleSize,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: durasi,
                    curve: MotionCurve.enter,
                    style: AppText.label.copyWith(
                      fontWeight: (aktif || selesai)
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: (aktif || selesai)
                          ? AppColors.onSurface
                          : AppColors.onSurfaceMuted.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                    child: Text(labels[i]),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _GarisPenghubung extends StatelessWidget {
  final bool aktif;
  final Duration durasi;

  const _GarisPenghubung({required this.aktif, required this.durasi});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(height: 2, color: AppColors.divider),
        AnimatedContainer(
          duration: durasi,
          curve: MotionCurve.glide,
          height: 2,
          width: aktif ? double.infinity : 0,
          color: AppColors.primary,
        ),
      ],
    );
  }
}
