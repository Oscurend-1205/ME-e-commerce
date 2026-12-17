
import 'package:material_ui/material_ui.dart';

import '../main.dart';

class HalamanSplashAnimasi extends StatefulWidget {
  const HalamanSplashAnimasi({super.key});

  @override
  State<HalamanSplashAnimasi> createState() =>
      _HalamanSplashAnimasiState();
}

class _HalamanSplashAnimasiState extends State<HalamanSplashAnimasi>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _backgroundScale;
  late final Animation<double> _backgroundOpacity;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );

    _backgroundScale = Tween<double>(
      begin: 1.12,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 1, curve: Curves.easeOutCubic),
      ),
    );

    _backgroundOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.3, curve: Curves.easeOut),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.48, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(
      begin: 0.8,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.65, curve: Curves.easeOut),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.68, curve: Curves.easeOutCubic),
      ),
    );

    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.78, curve: Curves.easeOut),
    );

    _progress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 600),
            pageBuilder: (_, _, _) => const HalamanUtamaNavigasi(),
            transitionsBuilder: (_, animation, _, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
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
    const background = Color(0xFFFAF8F4);
    const champagne = Color(0xFFB99A72);
    const darkText = Color(0xFF302A24);
    const mutedText = Color(0xFF8E8377);

    return Scaffold(
      backgroundColor: background,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // BACKGROUND FOTO FASHION
              FadeTransition(
                opacity: _backgroundOpacity,
                child: Transform.scale(
                  scale: _backgroundScale.value,
                  child: Image.asset(
                    'assets/images/fashion_splash.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: background,
                    ),
                  ),
                ),
              ),

              // GRADIENT PUTIH DAN BEIGE
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xF2FAF8F4),
                      Color(0xA6FAF8F4),
                      Color(0x66F4EBDD),
                      Color(0xCFFAF8F4),
                      Color(0xFFFAF8F4),
                    ],
                    stops: [0.0, 0.22, 0.48, 0.72, 1.0],
                  ),
                ),
              ),

              // SOFT CHAMPAGNE LIGHT
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.8, -0.5),
                    radius: 1.2,
                    colors: [
                      champagne.withValues(alpha: 0.20),
                      const Color(0x00FAF8F4),
                    ],
                  ),
                ),
              ),

              // SOFT WHITE VIGNETTE
              Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.0,
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0x33FFFFFF),
                    ],
                  ),
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 25,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // TOP BRAND
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: champagne,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'FASHION HOUSE',
                              style: TextStyle(
                                color: mutedText,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 4),

                      // LOGO ME
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 125,
                            height: 125,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // ACCENT LINE
                      Center(
                        child: Container(
                          width: 45 * _progress.value.clamp(0.0, 1.0),
                          height: 1.2,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFE8D8C2),
                                champagne,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // MAIN TITLE
                      FadeTransition(
                        opacity: _titleOpacity,
                        child: SlideTransition(
                          position: _titleSlide,
                          child: const Column(
                            children: [
                              Text(
                                'DEFINE YOUR STYLE',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: darkText,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 3.5,
                                  height: 1.4,
                                ),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Elegance in Every Detail',
                                style: TextStyle(
                                  color: mutedText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Spacer(flex: 3),

                      // BOTTOM LOADING
                      FadeTransition(
                        opacity: _subtitleOpacity,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: _progress.value,
                                minHeight: 2,
                                backgroundColor: const Color(0xFFE9E1D6),
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                  champagne,
                                ),
                              ),
                            ),

                            const SizedBox(height: 15),

                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'PREPARING YOUR EXPERIENCE',
                                  style: TextStyle(
                                    color: mutedText,
                                    fontSize: 9,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  '${(_progress.value * 100).toInt()}%',
                                  style: const TextStyle(
                                    color: champagne,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            const Text(
                              'A NEW EXPRESSION OF YOU',
                              style: TextStyle(
                                color: Color(0xFFB3A99D),
                                fontSize: 8,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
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
    );
  }
}
