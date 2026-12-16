import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'motion_tokens.dart';

/// Jenis elemen menentukan reaksi sentuhnya (design_mobile.md §8.3).
enum JenisTekan {
  /// Tombol CTA: scale 0.96.
  cta(0.96, 0, MotionCurve.morph),

  /// Kartu produk: scale 0.97 + naik 2px saat ditahan.
  kartu(0.97, -2, MotionCurve.spring),

  /// Chip: scale 0.94, cepat.
  chip(0.94, 0, MotionCurve.enter),

  /// Tombol lingkaran: scale 0.90.
  lingkaran(0.90, 0, MotionCurve.enter),

  /// Item list: scale 0.98.
  item(0.98, 0, MotionCurve.enter);

  final double skala;
  final double naik;
  final Curve kurva;

  const JenisTekan(this.skala, this.naik, this.kurva);
}

/// Reaksi sentuh tanpa splash Material. Satu widget untuk semua elemen yang
/// bisa ditekan, dengan varian per [jenis].
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final JenisTekan jenis;
  final String? semanticLabel;

  const PressableScale({
    super.key,
    required this.child,
    required this.onTap,
    this.jenis = JenisTekan.item,
    this.semanticLabel,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  final ValueNotifier<bool> _ditekan = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _ditekan.dispose();
    super.dispose();
  }

  void _atur(bool nilai) {
    if (widget.onTap == null) return;
    _ditekan.value = nilai;
  }

  @override
  Widget build(BuildContext context) {
    final motion = Motion.of(context);
    final durasi = motion.scaled(
      widget.jenis == JenisTekan.chip ? MotionDur.instant : MotionDur.tap,
    );

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _atur(true),
        onTapUp: (_) => _atur(false),
        onTapCancel: () => _atur(false),
        onTap: widget.onTap,
        child: ValueListenableBuilder<bool>(
          valueListenable: _ditekan,
          child: widget.child,
          builder: (context, ditekan, child) {
            return TweenAnimationBuilder<double>(
              tween: Tween<double>(end: ditekan ? 1 : 0),
              duration: durasi,
              curve: widget.jenis.kurva,
              child: child,
              builder: (context, t, child) => Transform.translate(
                offset: Offset(0, widget.jenis.naik * t),
                child: Transform.scale(
                  scale: 1 - (1 - widget.jenis.skala) * t,
                  child: child,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
