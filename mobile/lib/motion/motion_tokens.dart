import 'package:material_ui/material_ui.dart';

/// Token durasi gerak (design_mobile.md §8.1).
class MotionDur {
  MotionDur._();

  static const Duration instant = Duration(milliseconds: 90);
  static const Duration tap = Duration(milliseconds: 140);
  static const Duration quick = Duration(milliseconds: 220);
  static const Duration base = Duration(milliseconds: 320);
  static const Duration page = Duration(milliseconds: 420);
  static const Duration reveal = Duration(milliseconds: 520);
  static const Duration celebrate = Duration(milliseconds: 700);

  /// Ambient: auto-slide hero.
  static const Duration heroSlide = Duration(milliseconds: 4500);

  /// Jeda bertingkat antar elemen yang masuk.
  static const Duration staggerJudul = Duration(milliseconds: 70);
  static const Duration staggerChip = Duration(milliseconds: 40);
  static const Duration staggerKartu = Duration(milliseconds: 60);
}

/// Token kurva gerak (design_mobile.md §8.1).
class MotionCurve {
  MotionCurve._();

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve morph = Curves.easeInOutCubic;
  static const Curve spring = Curves.easeOutBack;
  static const Curve pop = Curves.elasticOut;
  static const Curve glide = Curves.fastOutSlowIn;
  static const Curve breathe = Curves.easeInOutSine;
}
