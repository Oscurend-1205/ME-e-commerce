import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/produk.dart';
import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Pemilih varian produk (ukuran + warna) dua langkah penyaringan,
/// bergaya chip pill design_mobile.md §6.
class PemilihVarian extends StatefulWidget {
  final List<Varian> daftarVarian;
  final Varian? varianTerpilih;
  final ValueChanged<Varian?> onPilih;

  const PemilihVarian({
    super.key,
    required this.daftarVarian,
    this.varianTerpilih,
    required this.onPilih,
  });

  @override
  State<PemilihVarian> createState() => _PemilihVarianState();
}

class _PemilihVarianState extends State<PemilihVarian> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  String? _ukuranTerpilih;
  String? _warnaTerpilih;

  @override
  void initState() {
    super.initState();
    if (widget.varianTerpilih != null) {
      _ukuranTerpilih = widget.varianTerpilih!.ukuran;
      _warnaTerpilih = widget.varianTerpilih!.warna;
    }
  }

  @override
  void didUpdateWidget(covariant PemilihVarian oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.varianTerpilih != oldWidget.varianTerpilih) {
      _tampilan.perbarui(() {
        _ukuranTerpilih = widget.varianTerpilih?.ukuran;
        _warnaTerpilih = widget.varianTerpilih?.warna;
      });
    }
  }

  List<String> get _daftarUkuran {
    final ukuranSet = <String>{};
    for (final v in widget.daftarVarian) {
      ukuranSet.add(v.ukuran);
    }
    return ukuranSet.toList();
  }

  List<String> get _daftarWarna {
    final warnaSet = <String>{};
    final sumber = _ukuranTerpilih != null
        ? widget.daftarVarian.where((v) => v.ukuran == _ukuranTerpilih)
        : widget.daftarVarian;
    for (final v in sumber) {
      warnaSet.add(v.warna);
    }
    return warnaSet.toList();
  }

  bool _ukuranHabis(String ukuran) {
    return widget.daftarVarian
        .where((v) => v.ukuran == ukuran)
        .every((v) => v.stok == 0);
  }

  bool _warnaHabis(String warna) {
    final sumber = _ukuranTerpilih != null
        ? widget.daftarVarian.where(
            (v) => v.ukuran == _ukuranTerpilih && v.warna == warna,
          )
        : widget.daftarVarian.where((v) => v.warna == warna);
    if (sumber.isEmpty) return true;
    return sumber.every((v) => v.stok == 0);
  }

  Varian? get _varianCocok {
    if (_ukuranTerpilih == null || _warnaTerpilih == null) return null;
    try {
      return widget.daftarVarian.firstWhere(
        (v) => v.ukuran == _ukuranTerpilih && v.warna == _warnaTerpilih,
      );
    } catch (_) {
      return null;
    }
  }

  void _pilihUkuran(String ukuran) {
    _tampilan.perbarui(() {
      _ukuranTerpilih = ukuran;
      if (_warnaTerpilih != null) {
        final masihAda = widget.daftarVarian.any(
          (v) => v.ukuran == ukuran && v.warna == _warnaTerpilih,
        );
        if (!masihAda) {
          _warnaTerpilih = null;
        }
      }
    });
    _cekDanPanggil();
  }

  void _pilihWarna(String warna) {
    _tampilan.perbarui(() {
      _warnaTerpilih = warna;
    });
    _cekDanPanggil();
  }

  void _cekDanPanggil() {
    widget.onPilih(_varianCocok);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final varianCocok = _varianCocok;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ukuran', style: AppText.title),
            const SizedBox(height: AppSpace.s12),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: _daftarUkuran.map((ukuran) {
                return _ChipVarian(
                  label: ukuran,
                  dipilih: _ukuranTerpilih == ukuran,
                  habis: _ukuranHabis(ukuran),
                  onTap: () => _pilihUkuran(ukuran),
                );
              }).toList(),
            ),

            const SizedBox(height: AppSpace.s20),

            Text('Warna', style: AppText.title),
            const SizedBox(height: AppSpace.s12),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: _daftarWarna.map((warna) {
                return _ChipVarian(
                  label: warna,
                  dipilih: _warnaTerpilih == warna,
                  habis: _warnaHabis(warna),
                  titikWarna: true,
                  onTap: () => _pilihWarna(warna),
                );
              }).toList(),
            ),

            const SizedBox(height: AppSpace.s16),

            // Informasi stok varian terpilih
            if (varianCocok != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s12,
                  vertical: AppSpace.s8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      varianCocok.stok > 0
                          ? Icons.check_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      size: 16,
                      color: varianCocok.stok > 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Flexible(
                      child: Text(
                        varianCocok.stok > 0
                            ? 'Stok varian ini tersedia: ${varianCocok.stok} unit'
                            : 'Stok varian ini habis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: varianCocok.stok > 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}

class _ChipVarian extends StatelessWidget {
  final String label;
  final bool dipilih;
  final bool habis;
  final bool titikWarna;
  final VoidCallback onTap;

  const _ChipVarian({
    required this.label,
    required this.dipilih,
    required this.habis,
    required this.onTap,
    this.titikWarna = false,
  });

  @override
  Widget build(BuildContext context) {
    final warnaTeks = habis
        ? AppColors.onSurfaceMuted
        : dipilih
        ? AppColors.onPrimary
        : AppColors.onSurface;

    return PressableScale(
      jenis: JenisTekan.chip,
      onTap: habis
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap();
            },
      semanticLabel: label,
      child: AnimatedContainer(
        duration: Motion.of(context).scaled(MotionDur.quick),
        curve: MotionCurve.enter,
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: BoxDecoration(
          color: habis
              ? AppColors.surfaceMuted.withValues(alpha: 0.6)
              : dipilih
              ? AppColors.primary
              : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (titikWarna) ...[
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: AppSpace.s8),
                decoration: BoxDecoration(
                  color: warnaTeks,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            Text(
              label,
              style: AppText.title.copyWith(
                fontSize: 13,
                color: warnaTeks,
                decoration: habis ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
