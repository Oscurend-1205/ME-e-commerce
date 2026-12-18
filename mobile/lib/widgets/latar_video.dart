import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Video latar yang diputar berulang, tanpa suara, memenuhi area (seperti
/// `BoxFit.cover`). Selama video belum siap, atau di platform yang tidak
/// mendukungnya, yang tampil hanyalah [cadangan] sehingga tata letak tidak
/// berubah dan tidak pernah muncul layar galat.
class LatarVideo extends StatefulWidget {
  /// Path aset, mis. `assets/videos/video-bg.mp4`.
  final String aset;

  /// Ditampilkan sebelum video siap atau bila video gagal dimuat.
  final Widget cadangan;

  const LatarVideo({
    super.key,
    required this.aset,
    this.cadangan = const SizedBox.shrink(),
  });

  @override
  State<LatarVideo> createState() => _LatarVideoState();
}

class _LatarVideoState extends State<LatarVideo> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _siap = false;

  /// Plugin video tersedia di Android, iOS, dan web (bukan Windows/Linux).
  static bool get _didukung =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_didukung) unawaited(_mulai());
  }

  Future<void> _mulai() async {
    final controller = VideoPlayerController.asset(
      widget.aset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      setState(() => _siap = true);
      await controller.play();
    } catch (_) {
      // Video hanyalah hiasan: bila gagal, cukup tampilkan cadangan.
      await controller.dispose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !_siap) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(c.play());
    } else if (state == AppLifecycleState.paused) {
      unawaited(c.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (!_siap || c == null) return widget.cadangan;

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
        ),
      ),
    );
  }
}
