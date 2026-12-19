import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../domain/asal_pengiriman.dart';

/// Info "barang dikirim dari toko ME" (hanya kecamatan, kota, provinsi).
class InfoAsalPengiriman extends StatelessWidget {
  final AsalPengiriman asal;

  const InfoAsalPengiriman({super.key, required this.asal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.cardAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.storefront_outlined,
            size: 20,
            color: AppColors.onSurface,
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Barang dikirim dari toko ME',
                  style: AppText.title.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(asal.label, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
