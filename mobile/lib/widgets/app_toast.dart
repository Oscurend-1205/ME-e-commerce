import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';

/// Umpan balik ringan pengganti SnackBar (design_mobile.md §8.10): pill yang
/// turun dari atas, bertahan 2400ms, lalu naik keluar.
class AppToast {
  AppToast._();

  static OverlayEntry? _aktif;

  static void tampilkan(
    BuildContext context, {
    required String pesan,
    IconData ikon = Icons.check_circle_outline_rounded,
    Color warnaIkon = AppColors.onSurface,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _aktif?.remove();
    _aktif = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastWidget(
        pesan: pesan,
        ikon: ikon,
        warnaIkon: warnaIkon,
        onSelesai: () {
          if (_aktif == entry) _aktif = null;
          entry.remove();
        },
      ),
    );
    _aktif = entry;
    overlay.insert(entry);
  }
}

class _ToastWidget extends StatefulWidget {
  final String pesan;
  final IconData ikon;
  final Color warnaIkon;
  final VoidCallback onSelesai;

  const _ToastWidget({
    required this.pesan,
    required this.ikon,
    required this.warnaIkon,
    required this.onSelesai,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _mulai = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mulai) return;
    _mulai = true;
    final motion = Motion.of(context);
    _c.duration = motion.scaled(MotionDur.base);
    _c.reverseDuration = motion.scaled(MotionDur.quick);
    _c.forward();
    _timer = Timer(const Duration(milliseconds: 2400), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onSelesai();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final atas = MediaQuery.of(context).padding.top + AppSpace.s12;
    final masuk = CurvedAnimation(
      parent: _c,
      curve: MotionCurve.spring,
      reverseCurve: MotionCurve.exit,
    );

    return Positioned(
      top: atas,
      left: AppSpace.layar,
      right: AppSpace.layar,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _c,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -1.2),
              end: Offset.zero,
            ).animate(masuk),
            child: Center(
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s20,
                    vertical: AppSpace.s12,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.pillAll,
                    boxShadow: AppShadows.lift,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(widget.ikon, size: 18, color: widget.warnaIkon),
                      const SizedBox(width: AppSpace.s8),
                      Flexible(
                        child: Text(
                          widget.pesan,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title.copyWith(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
