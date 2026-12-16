import 'package:material_ui/material_ui.dart';

import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Kartu `surface` radius 20 + border divider + padding 16 (§6). Pengganti
/// `Card` Material. [onTap] membungkus dengan [PressableScale] varian kartu.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color? warna;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s16),
    this.onTap,
    this.semanticLabel,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    final kartu = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: warna ?? AppColors.surface,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );

    if (onTap == null) return kartu;

    return PressableScale(
      jenis: JenisTekan.kartu,
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: kartu,
    );
  }
}
