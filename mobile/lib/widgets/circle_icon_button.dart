import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';

/// Tombol lingkaran 44px (design_mobile.md §6). Varian [glass] untuk di atas
/// foto. [badge] menampilkan angka kecil di pojok kanan atas.
class CircleIconButton extends StatelessWidget {
  final IconData ikon;
  final VoidCallback? onTap;
  final String tooltip;
  final double ukuran;
  final bool glass;
  final Widget? badge;

  const CircleIconButton({
    super.key,
    required this.ikon,
    required this.onTap,
    required this.tooltip,
    this.ukuran = AppSize.headerButton,
    this.badge,
  }) : glass = false;

  const CircleIconButton.glass({
    super.key,
    required this.ikon,
    required this.onTap,
    required this.tooltip,
    this.ukuran = AppSize.headerButton,
    this.badge,
  }) : glass = true;

  @override
  Widget build(BuildContext context) {
    final ikonWidget = Icon(
      ikon,
      size: 20,
      color: glass ? AppColors.onPhoto : AppColors.onSurface,
    );

    Widget lingkaran = glass
        ? ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: ukuran,
                height: ukuran,
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: ikonWidget,
              ),
            ),
          )
        : Container(
            width: ukuran,
            height: ukuran,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: AppShadows.soft,
            ),
            child: ikonWidget,
          );

    if (badge != null) {
      lingkaran = Stack(
        clipBehavior: Clip.none,
        children: [
          lingkaran,
          Positioned(right: -2, top: -2, child: badge!),
        ],
      );
    }

    return Tooltip(
      message: tooltip,
      child: PressableScale(
        jenis: JenisTekan.lingkaran,
        onTap: onTap,
        semanticLabel: tooltip,
        child: lingkaran,
      ),
    );
  }
}
