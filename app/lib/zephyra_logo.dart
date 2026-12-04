import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The ZEPHYRA logo from the website: an amber-to-teal ring with a gap at
/// the bottom and a "Z" inside. [ring] and [mark] (0..1) draw it in,
/// [spin] rotates the ring (radians) and [glow] (0..1) sets the soft halo.
class ZephyraLogo extends StatelessWidget {
  final double size;
  final double ring;
  final double mark;
  final double spin;
  final double glow;
  const ZephyraLogo(
      {super.key, required this.size, this.ring = 1, this.mark = 1, this.spin = 0, this.glow = 1});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _ZLogoPainter(ring, mark, spin, glow)),
      );
}

class _ZLogoPainter extends CustomPainter {
  final double ring, mark, spin, glow;
  _ZLogoPainter(this.ring, this.mark, this.spin, this.glow);

  static const _ink = Color(0xFFF5F5F2);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 32; // the website logo uses a 32 x 32 box
    final c = Offset(16 * s, 16 * s);
    final r = 14 * s;
    final w = 2.4 * s;
    final rect = Rect.fromCircle(center: c, radius: r);

    if (glow > 0) {
      canvas.drawCircle(
          c,
          r * 1.35,
          Paint()
            ..shader = RadialGradient(colors: [
              fade(ZPalette.amber, 0.16 * glow),
              fade(ZPalette.teal, 0.06 * glow),
              const Color(0x00000000),
            ], stops: const [0, 0.55, 1])
                .createShader(Rect.fromCircle(center: c, radius: r * 1.35)));
    }

    // Ring: 270 degrees starting at 120 degrees, gradient amber (right) to teal (left).
    final sweep = (66 / 14) * ring.clamp(0.0, 1.0);
    if (sweep > 0.001) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(spin);
      canvas.translate(-c.dx, -c.dy);
      const a = -15 * math.pi / 180;
      final shader = LinearGradient(
        begin: Alignment(math.cos(a), math.sin(a)),
        end: Alignment(-math.cos(a), -math.sin(a)),
        colors: const [ZPalette.amber, ZPalette.teal],
      ).createShader(rect);
      const start = 120 * math.pi / 180;
      if (glow > 0) {
        canvas.drawArc(
            rect,
            start,
            sweep,
            false,
            Paint()
              ..shader = shader
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 1.6
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFFFFFFF).withAlpha((110 * glow).round())
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 1.2));
      }
      canvas.drawArc(
          rect,
          start,
          sweep,
          false,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round);
      canvas.restore();
    }

    // "Z": M10 11.5 h12 l-12 9 h12, drawn in progressively.
    final m = mark.clamp(0.0, 1.0);
    if (m > 0.001) {
      final z = Path()
        ..moveTo(10 * s, 11.5 * s)
        ..lineTo(22 * s, 11.5 * s)
        ..lineTo(10 * s, 20.5 * s)
        ..lineTo(22 * s, 20.5 * s);
      final paint = Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final metric in z.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * m), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ZLogoPainter o) =>
      o.ring != ring || o.mark != mark || o.spin != spin || o.glow != glow;
}
