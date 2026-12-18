import 'package:material_ui/material_ui.dart';

import '../motion/fade_slide_in.dart';
import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Baris chip kategori dengan satu indikator hitam yang BERPINDAH antar chip
/// (design_mobile.md §8.5 no. 8), bukan chip yang berganti warna sendiri.
class CategoryChipBar extends StatefulWidget {
  final List<String> label;
  final int indeksAktif;
  final ValueChanged<int> onPilih;
  final bool animasiMasuk;

  const CategoryChipBar({
    super.key,
    required this.label,
    required this.indeksAktif,
    required this.onPilih,
    this.animasiMasuk = true,
  });

  @override
  State<CategoryChipBar> createState() => _CategoryChipBarState();
}

class _CategoryChipBarState extends State<CategoryChipBar> {
  final GlobalKey _kunciStack = GlobalKey();
  late List<GlobalKey> _kunciChip;
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<Rect?> _rectAktif = ValueNotifier<Rect?>(null);

  @override
  void initState() {
    super.initState();
    _kunciChip = List.generate(widget.label.length, (_) => GlobalKey());
    WidgetsBinding.instance.addPostFrameCallback((_) => _ukurIndikator());
    // Ukur ulang setelah chip selesai bergeser masuk (posisi akhir).
    if (widget.animasiMasuk) {
      Future.delayed(
        MotionDur.base + MotionDur.staggerChip * widget.label.length,
        _ukurIndikator,
      );
    }
  }

  @override
  void didUpdateWidget(covariant CategoryChipBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label.length != widget.label.length) {
      _kunciChip = List.generate(widget.label.length, (_) => GlobalKey());
    }
    if (oldWidget.indeksAktif != widget.indeksAktif ||
        oldWidget.label.length != widget.label.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ukurIndikator();
        _gulirKeAktif();
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _rectAktif.dispose();
    super.dispose();
  }

  void _ukurIndikator() {
    if (!mounted) return;
    final stackBox =
        _kunciStack.currentContext?.findRenderObject() as RenderBox?;
    final chipBox =
        _kunciChip[widget.indeksAktif].currentContext?.findRenderObject()
            as RenderBox?;
    if (stackBox == null || chipBox == null) return;
    final posisi = chipBox.localToGlobal(Offset.zero, ancestor: stackBox);
    _rectAktif.value = posisi & chipBox.size;
  }

  void _gulirKeAktif() {
    final ctx = _kunciChip[widget.indeksAktif].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: Motion.of(context).scaled(MotionDur.base),
      curve: MotionCurve.glide,
    );
  }

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);

    return SizedBox(
      height: AppSize.chip,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        child: Stack(
          key: _kunciStack,
          children: [
            // Indikator hitam bersama yang meluncur antar chip.
            ValueListenableBuilder<Rect?>(
              valueListenable: _rectAktif,
              builder: (context, rect, _) {
                if (rect == null) return const SizedBox.shrink();
                return AnimatedPositioned(
                  duration: motion.scaled(MotionDur.base),
                  curve: MotionCurve.spring,
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                );
              },
            ),
            Row(
              children: [
                for (var i = 0; i < widget.label.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      right: i == widget.label.length - 1 ? 0 : AppSpace.s8,
                    ),
                    child: FadeSlideIn(
                      aktif: widget.animasiMasuk,
                      delay: MotionDur.staggerChip * i,
                      durasi: MotionDur.base,
                      dari: const Offset(24, 0),
                      child: _Chip(
                        key: _kunciChip[i],
                        label: widget.label[i],
                        aktif: i == widget.indeksAktif,
                        onTap: () => widget.onPilih(i),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _Chip({
    super.key,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final durasi = Motion.of(context).scaled(MotionDur.quick);
    return PressableScale(
      jenis: JenisTekan.chip,
      onTap: onTap,
      semanticLabel: 'Kategori $label',
      child: AnimatedContainer(
        duration: durasi,
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // Latar non-aktif; chip aktif transparan agar indikator terlihat.
          color: aktif ? Colors.transparent : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        child: AnimatedDefaultTextStyle(
          duration: durasi,
          style: AppText.button.copyWith(
            color: aktif ? AppColors.onPrimary : AppColors.onSurface,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
