import 'package:material_ui/material_ui.dart';

/// Token warna ME (design_mobile.md §2, varian hybrid monokrom).
///
/// Struktur token mengikuti dokumen desain, nilainya tetap identitas
/// hitam-putih ME. Aksen biru/iridescent hanya untuk fitur asisten AI.
class AppColors {
  AppColors._();

  // Netral
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF2F2F3);
  static const Color onSurface = Color(0xFF111113);
  static const Color onSurfaceMuted = Color(0xFF8B8C8E);
  static const Color divider = Color(0xFFECECEE);

  // Aksi
  static const Color primary = Color(0xFF121212);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Semantik — hanya teks, ikon, badge kecil, atau border.
  static const Color star = Color(0xFFF5A623);
  static const Color success = Color(0xFF2E9E6B);
  static const Color danger = Color(0xFFE4573D);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3F8FE8);

  // Overlay foto editorial (transparan → 0.45 hitam).
  static const Color scrimTop = Color(0x00000000);
  static const Color scrimBottom = Color(0x73000000);

  // Glass di atas foto.
  static const Color glassFill = Color(0x2EFFFFFF);
  static const Color glassBorder = Color(0x4DFFFFFF);
  static const Color onPhoto = Color(0xFFFFFFFF);
  static const Color onPhotoMuted = Color(0xD9FFFFFF);
}
