import 'package:material_ui/material_ui.dart';

import 'motion_tokens.dart';

/// Helper gerak global (design_mobile.md §8.11).
///
/// Saat pengguna mematikan animasi di pengaturan aksesibilitas, semua durasi
/// dipangkas menjadi [MotionDur.instant] dan animasi ambient dimatikan.
class Motion {
  final bool dikurangi;

  const Motion._(this.dikurangi);

  static Motion of(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    final dikurangi =
        (mq?.disableAnimations ?? false) || (mq?.accessibleNavigation ?? false);
    return Motion._(dikurangi);
  }

  Duration scaled(Duration durasi) =>
      dikurangi && durasi > MotionDur.instant ? MotionDur.instant : durasi;

  Duration delay(Duration jeda) => dikurangi ? Duration.zero : jeda;

  bool get ambientAktif => !dikurangi;
}
