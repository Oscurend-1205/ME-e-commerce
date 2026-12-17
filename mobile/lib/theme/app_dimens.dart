import 'package:material_ui/material_ui.dart';

/// Radius, jarak, dan tinggi elemen (design_mobile.md §4).
class AppRadius {
  AppRadius._();

  static const double pill = 999;
  static const double card = 20;
  static const double thumb = 16;
  static const double panel = 28;

  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius thumbAll = BorderRadius.all(Radius.circular(thumb));
  static const BorderRadius panelAll = BorderRadius.all(Radius.circular(panel));
}

class AppSpace {
  AppSpace._();

  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s10 = 10;
  static const double s12 = 12;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;

  /// Padding horizontal layar.
  static const double layar = 20;

  /// Jarak antar section vertikal.
  static const double section = 24;

  /// Jarak konten terakhir ke bottom nav.
  static const double bawah = 96;
}

class AppSize {
  AppSize._();

  static const double cta = 58;
  static const double searchBar = 56;
  static const double chip = 40;
  static const double headerButton = 44;
  static const double smallButton = 36;
  static const double headerIkon = 22;
  static const double header = 56;
}
