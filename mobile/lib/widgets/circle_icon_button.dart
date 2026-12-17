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
      size: AppSize.headerIkon,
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
          Positioned(
            right: LencanaHeader.jarak,
            top: LencanaHeader.jarak,
            child: IgnorePointer(child: badge!),
          ),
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

/// Lencana angka seragam untuk semua tombol header (satu warna, satu bentuk).
class LencanaHeader extends StatelessWidget {
  final int jumlah;
  const LencanaHeader({super.key, required this.jumlah});

  /// Posisi lencana di dalam kotak tombol [AppSize.headerButton].
  static const double jarak = 4;

  @override
  Widget build(BuildContext context) {
    if (jumlah <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.surface, width: 1.5),
      ),
      child: Text(
        jumlah > 99 ? '99+' : '$jumlah',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
