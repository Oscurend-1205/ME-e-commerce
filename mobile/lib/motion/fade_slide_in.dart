import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'motion_tokens.dart';

/// Animasi masuk satu elemen: fade + geser + skala (design_mobile.md §8.4).
///
/// [aktif] = false menampilkan child langsung tanpa animasi — dipakai agar
/// animasi masuk tidak diulang saat kembali dari layar lain.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration durasi;
  final Offset dari;
  final double skalaAwal;
  final Curve kurva;
  final bool aktif;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.durasi = MotionDur.base,
    this.dari = const Offset(0, 20),
    this.skalaAwal = 1,
    this.kurva = MotionCurve.enter,
    this.aktif = true,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _dimulai = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.durasi);
    if (!widget.aktif) _c.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dimulai || !widget.aktif) return;
    _dimulai = true;
    final motion = Motion.of(context);
    _c.duration = motion.scaled(widget.durasi);
    final jeda = motion.delay(widget.delay);
    if (jeda == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(jeda, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        // Opacity memakai kurva enter agar tidak ikut melewati 1 saat spring.
        final t = widget.kurva.transform(_c.value);
        final o = MotionCurve.enter.transform(_c.value).clamp(0.0, 1.0);
        final s = widget.skalaAwal + (1 - widget.skalaAwal) * t;
        return Opacity(
          opacity: o,
          child: Transform.translate(
            offset: Offset(widget.dari.dx * (1 - t), widget.dari.dy * (1 - t)),
            child: Transform.scale(scale: s, child: child),
          ),
        );
      },
    );
  }
}
