import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../domain/aturan_midtrans.dart';

/// Lembar bawah "Ubah ke bayar di tempat" dengan pilihan alasan lengkap.
/// Mengembalikan alasan akhir, atau null bila ditutup tanpa konfirmasi.
Future<String?> tampilkanLembarUbahKeCod(BuildContext context, int total) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _LembarUbahKeCod(total: total),
  );
}

class _LembarUbahKeCod extends StatefulWidget {
  final int total;
  const _LembarUbahKeCod({required this.total});

  @override
  State<_LembarUbahKeCod> createState() => _LembarUbahKeCodState();
}

class _LembarUbahKeCodState extends State<_LembarUbahKeCod> {
  final TextEditingController _alasanController = TextEditingController();
  final ValueNotifier<String?> _alasanTerpilih = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _alasanController.dispose();
    _alasanTerpilih.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _alasanTerpilih,
      builder: (context, alasanTerpilih, _) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.panel),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ],
          ),
          padding: EdgeInsets.only(
            left: AppSpace.s20,
            right: AppSpace.s20,
            top: AppSpace.s20,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.s24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpace.s16),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ubah ke bayar di tempat',
                            style: AppText.h2.copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            'Pembayaran tunai kepada kurir',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    CircleIconButton(
                      ikon: Icons.close_rounded,
                      tooltip: 'Tutup',
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s16),
                Container(
                  padding: const EdgeInsets.all(AppSpace.s12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.cardAll,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.onSurface,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(
                          'Anda akan membayar ${formatRupiah(widget.total)} langsung kepada kurir saat barang tiba.',
                          style: AppText.caption.copyWith(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Text('Pilih alasan pengalihan', style: AppText.title),
                const SizedBox(height: AppSpace.s8),
                ...AturanMidtrans.alasanCod.map((alasan) {
                  final terpilih = alasanTerpilih == alasan;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s8),
                    child: GestureDetector(
                      onTap: () {
                        _alasanTerpilih.value = alasan;
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s16,
                          vertical: AppSpace.s12,
                        ),
                        decoration: BoxDecoration(
                          color: terpilih
                              ? AppColors.primary.withValues(alpha: 0.06)
                              : AppColors.surface,
                          borderRadius: AppRadius.cardAll,
                          border: Border.all(
                            color: terpilih
                                ? AppColors.primary
                                : AppColors.divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              terpilih
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: terpilih
                                  ? AppColors.primary
                                  : AppColors.onSurfaceMuted,
                            ),
                            const SizedBox(width: AppSpace.s12),
                            Expanded(
                              child: Text(
                                alasan,
                                style: AppText.body.copyWith(
                                  color: terpilih
                                      ? AppColors.onSurface
                                      : AppColors.onSurfaceMuted,
                                  fontWeight: terpilih
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (alasanTerpilih != null &&
                    alasanTerpilih.contains('lainnya')) ...[
                  const SizedBox(height: AppSpace.s8),
                  TextField(
                    controller: _alasanController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Tulis alasan Anda…',
                      hintStyle: AppText.caption,
                      filled: true,
                      fillColor: AppColors.surfaceMuted,
                      contentPadding: const EdgeInsets.all(AppSpace.s12),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.cardAll,
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.cardAll,
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppRadius.cardAll,
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                    style: AppText.body,
                  ),
                ],
                const SizedBox(height: AppSpace.s20),
                PrimaryPillButton(
                  label: 'Konfirmasi ganti ke COD',
                  onPressed: alasanTerpilih == null
                      ? null
                      : () {
                          Navigator.pop(
                            context,
                            AturanMidtrans.alasanAkhir(
                              alasanTerpilih,
                              _alasanController.text,
                            ),
                          );
                        },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
