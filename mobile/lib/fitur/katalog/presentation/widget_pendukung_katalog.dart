import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';

/// Banner Teks Berjalan Animasi Kontinu (Marquee Running Ribbon)
class MarqueeRunningText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final double height;

  const MarqueeRunningText({
    super.key,
    required this.text,
    required this.style,
    this.height = 36,
  });

  @override
  State<MarqueeRunningText> createState() => _MarqueeRunningTextState();
}

class _MarqueeRunningTextState extends State<MarqueeRunningText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _animController =
        AnimationController(vsync: this, duration: const Duration(seconds: 250))
          ..addListener(() {
            if (!mounted) return;
            if (_scrollController.hasClients &&
                _scrollController.position.hasContentDimensions) {
              final max = _scrollController.position.maxScrollExtent;
              if (max.isFinite && max > 0) {
                final target = _animController.value * max;
                if (target.isFinite) {
                  _scrollController.jumpTo(target);
                }
              }
            }
          });
    _animController.repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      color: TemaAplikasi.primary,
      alignment: Alignment.center,
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        itemCount: 15,
        itemBuilder: (context, index) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.text, style: widget.style),
                  const SizedBox(width: 20),
                  const Icon(Icons.circle, size: 4, color: Colors.white54),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Progress bar scroll di header yang hanya me-rebuild dirinya sendiri,
/// sehingga offset scroll tidak memicu rebuild seluruh halaman.
class HeaderScrollProgress extends StatefulWidget
    implements PreferredSizeWidget {
  const HeaderScrollProgress({super.key, required this.controller});

  final ScrollController controller;

  @override
  Size get preferredSize => const Size.fromHeight(2);

  @override
  State<HeaderScrollProgress> createState() => _HeaderScrollProgressState();
}

class _HeaderScrollProgressState extends State<HeaderScrollProgress> {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_perbarui);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_perbarui);
    _progress.dispose();
    super.dispose();
  }

  void _perbarui() {
    if (!mounted || !widget.controller.hasClients) return;
    final maxScroll = widget.controller.position.maxScrollExtent;
    final progress = maxScroll > 0
        ? (widget.controller.offset / maxScroll).clamp(0.0, 1.0)
        : 0.0;
    if ((progress - _progress.value).abs() > 0.005) {
      _progress.value = progress;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      builder: (context, progress, _) {
        if (progress <= 0) return const SizedBox(height: 2);
        return LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.transparent,
          valueColor: const AlwaysStoppedAnimation<Color>(TemaAplikasi.primary),
          minHeight: 2,
        );
      },
    );
  }
}
