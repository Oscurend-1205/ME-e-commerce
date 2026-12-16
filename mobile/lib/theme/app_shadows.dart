import 'package:material_ui/material_ui.dart';

/// Bayangan lebar & lembut (design_mobile.md §4). Tidak ada blur < 20.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> lift = [
    BoxShadow(color: Color(0x1A000000), blurRadius: 32, offset: Offset(0, 12)),
  ];

  /// Hanya untuk elemen beraksen AI.
  static const List<BoxShadow> glow = [
    BoxShadow(color: Color(0x733F8FE8), blurRadius: 28, spreadRadius: 2),
  ];
}
