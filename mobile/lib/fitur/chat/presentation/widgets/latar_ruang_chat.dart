import 'package:material_ui/material_ui.dart';

import '../../../../widgets/foto_dummy.dart';

/// Latar ruang chat: gambar latar grup (bila ada) atau latar fancy bawaan.
class LatarRoomChat extends StatelessWidget {
  final String? url;
  const LatarRoomChat({super.key, this.url});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return const LatarRoomChatFancy();
    return Stack(
      fit: StackFit.expand,
      children: [
        FotoDummy.bangunGambar(
          url: url!,
          fit: BoxFit.cover,
          fallbackWidget: const LatarRoomChatFancy(),
        ),
        // Selaput putih tipis agar gelembung & teks tetap terbaca.
        ColoredBox(color: Colors.white.withValues(alpha: 0.28)),
      ],
    );
  }
}

/// Latar belakang roomchat bernuansa hangat + pola geometris atelier halus.
class LatarRoomChatFancy extends StatelessWidget {
  const LatarRoomChatFancy({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF9F6F0), Color(0xFFEDE4D5)],
        ),
      ),
      child: CustomPaint(painter: PelukisPolaFancy()),
    );
  }
}

class PelukisPolaFancy extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final garis = Paint()
      ..color = const Color(0x148B7355)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final titik = Paint()
      ..color = const Color(0x188B7355)
      ..style = PaintingStyle.fill;

    const jarak = 52.0;
    for (double y = 0; y < size.height + jarak; y += jarak) {
      for (double x = 0; x < size.width + jarak; x += jarak) {
        final offsetX = ((y ~/ jarak).isOdd) ? jarak / 2 : 0.0;
        final cx = x + offsetX;
        final cy = y;
        final path = Path()
          ..moveTo(cx, cy - 10)
          ..lineTo(cx + 10, cy)
          ..lineTo(cx, cy + 10)
          ..lineTo(cx - 10, cy)
          ..close();
        canvas.drawPath(path, garis);
        canvas.drawCircle(Offset(cx, cy), 1.6, titik);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

