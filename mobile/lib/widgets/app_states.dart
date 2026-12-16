import 'package:material_ui/material_ui.dart';

import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import 'pill_buttons.dart';

/// State kosong standar (§5): ikon 64px `surfaceMuted`, judul `title`,
/// satu baris `body`, lalu satu tombol pill sekunder opsional.
class AppEmptyState extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String? pesan;
  final String? labelAksi;
  final VoidCallback? onAksi;

  const AppEmptyState({
    super.key,
    required this.ikon,
    required this.judul,
    this.pesan,
    this.labelAksi,
    this.onAksi,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32),
        child: FadeSlideIn(
          dari: const Offset(0, 16),
          durasi: MotionDur.base,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(ikon, size: 64, color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: AppSpace.s24),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
              if (pesan != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  pesan!,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body,
                ),
              ],
              if (labelAksi != null && onAksi != null) ...[
                const SizedBox(height: AppSpace.s24),
                SizedBox(
                  width: 220,
                  child: SecondaryPillButton(
                    label: labelAksi!,
                    onPressed: onAksi,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// State galat (§8.9): kartu bergetar dua kali lalu teks error fade-in.
/// [onCobaLagi] menampilkan tombol pill sekunder "Coba lagi".
class AppErrorState extends StatefulWidget {
  final String judul;
  final String pesan;
  final VoidCallback? onCobaLagi;

  const AppErrorState({
    super.key,
    this.judul = 'Terjadi kesalahan',
    required this.pesan,
    this.onCobaLagi,
  });

  @override
  State<AppErrorState> createState() => _AppErrorStateState();
}

class _AppErrorStateState extends State<AppErrorState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: MotionDur.quick,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gerak = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -8), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 8, end: -5), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -5, end: 0), weight: 25),
    ]).animate(CurvedAnimation(parent: _c, curve: MotionCurve.enter));

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Transform.translate(
            offset: Offset(gerak.value * _c.value, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_off_rounded,
                    size: 64,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
                Text(
                  widget.judul,
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpace.s8),
                Text(
                  widget.pesan,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body,
                ),
                if (widget.onCobaLagi != null) ...[
                  const SizedBox(height: AppSpace.s24),
                  SizedBox(
                    width: 220,
                    child: SecondaryPillButton(
                      label: 'Coba lagi',
                      ikon: Icons.refresh_rounded,
                      onPressed: widget.onCobaLagi,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
