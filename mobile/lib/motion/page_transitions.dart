import 'package:material_ui/material_ui.dart';

import 'motion_tokens.dart';

/// Daftar → detail: fade-through (design_mobile.md §8.6).
/// Halaman lama memudar keluar, halaman baru masuk dengan fade + skala
/// 0.94 → 1.0. Kembali memakai durasi page × 0.8.
Route<T> fadeThroughRoute<T>(Widget halaman, {RouteSettings? settings}) {
  return PageRouteBuilder<T>(
    settings: settings,
    transitionDuration: MotionDur.page,
    reverseTransitionDuration: MotionDur.page * 0.8,
    pageBuilder: (context, animation, secondaryAnimation) => halaman,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final masuk = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.3, 1, curve: MotionCurve.enter),
        reverseCurve: const Interval(0.3, 1, curve: MotionCurve.exit),
      );
      final keluar = CurvedAnimation(
        parent: secondaryAnimation,
        curve: const Interval(0, 0.3, curve: MotionCurve.exit),
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(keluar),
        child: FadeTransition(
          opacity: masuk,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(masuk),
            child: child,
          ),
        ),
      );
    },
  );
}
