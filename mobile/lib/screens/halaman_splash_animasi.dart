import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme.dart';

/// Layar animasi loading pembuka saat masuk ke aplikasi ME.
/// Menampilkan tipografi editorial, garis aksen bergerak, dan indikator muat
/// minimalis sebelum transisi halus ke [HalamanUtamaNavigasi].
class HalamanSplashAnimasi extends StatefulWidget {
  const HalamanSplashAnimasi({super.key});

  @override
  State<HalamanSplashAnimasi> createState() => _HalamanSplashAnimasiState();
}

class _HalamanSplashAnimasiState extends State<HalamanSplashAnimasi>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _lineWidthFactor;
  late final Animation<double> _subtitleOpacity;
  late final Animation<Offset> _subtitleOffset;
  late final Animation<double> _progressValue;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.48, curve: Curves.easeOutCubic),
      ),
    );
    _lineWidthFactor = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.65, curve: Curves.easeInOutCubic),
    );
    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.72, curve: Curves.easeOut),
    );
    _subtitleOffset = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _progressValue = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 450),
            pageBuilder: (_, _, _) => const HalamanUtamaNavigasi(),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaAplikasi.surfaceWhite,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Text(
                            'ME',
                            style: GoogleFonts.playfairDisplay(
                              color: TemaAplikasi.primary,
                              fontSize: 56,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 12,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 140,
                        child: Align(
                          alignment: Alignment.center,
                          child: FractionallySizedBox(
                            widthFactor: _lineWidthFactor.value.clamp(0.0, 1.0),
                            child: Container(
                              height: 1.2,
                              color: TemaAplikasi.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeTransition(
                        opacity: _subtitleOpacity,
                        child: SlideTransition(
                          position: _subtitleOffset,
                          child: const Text(
                            'ATELIER  ·  MINIMALIST FASHION',
                            style: TextStyle(
                              color: TemaAplikasi.secondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 3.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 48,
                  right: 48,
                  bottom: 44,
                  child: FadeTransition(
                    opacity: _logoOpacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(1),
                          child: LinearProgressIndicator(
                            value: _progressValue.value,
                            minHeight: 2,
                            backgroundColor: TemaAplikasi.surfaceContainerHigh,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              TemaAplikasi.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'MEMUAT KOLEKSI...',
                          style: TextStyle(
                            color: TemaAplikasi.mutedGray,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
