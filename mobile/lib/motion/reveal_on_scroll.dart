import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'motion_tokens.dart';

/// Memutar animasi masuk satu kali saat elemen pertama kali terlihat di
/// viewport (bukan saat dibangun), untuk section landing page yang panjang.
class RevealOnScroll extends StatefulWidget {
  final Widget child;
  final Offset dari;
  final double skalaAwal;
  final Duration durasi;
  final Duration delay;
  final Curve kurva;

  /// Porsi tinggi viewport tempat animasi dipicu (0.88 = sedikit sebelum
  /// elemen mencapai bawah layar).
  final double ambang;

  const RevealOnScroll({
    super.key,
    required this.child,
    this.dari = const Offset(0, 32),
    this.skalaAwal = 1,
    this.durasi = MotionDur.reveal,
    this.delay = Duration.zero,
    this.kurva = MotionCurve.enter,
    this.ambang = 0.88,
  });

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  ScrollPosition? _posisi;
  bool _terpicu = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = Motion.of(context);
    _c.duration = motion.scaled(widget.durasi);
    if (motion.dikurangi) {
      _terpicu = true;
      _c.value = 1;
      return;
    }
    // Selalu ikuti gulir vertikal halaman, juga untuk elemen di dalam
    // list horizontal.
    final posisiBaru = Scrollable.maybeOf(
      context,
      axis: Axis.vertical,
    )?.position;
    if (posisiBaru != _posisi) {
      _posisi?.removeListener(_periksa);
      _posisi = posisiBaru;
      _posisi?.addListener(_periksa);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _periksa());
  }

  void _periksa() {
    if (_terpicu || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final atas = box.localToGlobal(Offset.zero).dy;
    final tinggiLayar = MediaQuery.of(context).size.height;
    if (atas < tinggiLayar * widget.ambang) {
      _terpicu = true;
      _posisi?.removeListener(_periksa);
      Future.delayed(Motion.of(context).delay(widget.delay), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _posisi?.removeListener(_periksa);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = widget.kurva.transform(_c.value);
        final o = MotionCurve.enter.transform(_c.value).clamp(0.0, 1.0);
        return Opacity(
          opacity: o,
          child: Transform.translate(
            offset: widget.dari * (1 - t),
            child: Transform.scale(
              scale: widget.skalaAwal + (1 - widget.skalaAwal) * t,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
