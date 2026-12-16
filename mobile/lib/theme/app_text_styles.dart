import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Skala tipografi ME: Playfair Display untuk judul editorial,
/// DM Sans untuk UI & isi. Logo "ME" memakai [logo] (Inter) dan tidak diubah.
class AppText {
  AppText._();

  static const String _serif = 'Playfair Display';
  static const String _sans = 'DM Sans';
  static const String _logo = 'Inter';

  static const TextStyle display = TextStyle(
    fontFamily: _serif,
    fontSize: 40,
    fontWeight: FontWeight.w500,
    height: 1.1,
    letterSpacing: -0.5,
    color: AppColors.onSurface,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: _serif,
    fontSize: 30,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.3,
    color: AppColors.onSurface,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: _serif,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.2,
    color: AppColors.onSurface,
  );

  static const TextStyle title = TextStyle(
    fontFamily: _sans,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.onSurface,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.onSurfaceMuted,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: _sans,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.onSurfaceMuted,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _sans,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.2,
    color: AppColors.onSurfaceMuted,
  );

  static const TextStyle button = TextStyle(
    fontFamily: _sans,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.2,
    color: AppColors.onSurface,
  );

  static const TextStyle price = TextStyle(
    fontFamily: _sans,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.3,
    color: AppColors.onSurface,
  );

  static const TextStyle priceSmall = TextStyle(
    fontFamily: _sans,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.2,
    color: AppColors.onSurface,
  );

  static const TextStyle logo = TextStyle(
    fontFamily: _logo,
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.5,
    color: AppColors.onSurface,
  );
}
