import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Drawing of the current pendant (matches the final 3D case, 84 x 117 mm):
/// domed oval front, raised ZEPHYRA name, four engraved slashes, USB-C on the
/// left, toggle switch on the right and the two ion brushes at the bottom.
/// There is no light on the pendant. When [ionOn] is true a faint animated
/// "ion flow" is drawn under the brushes — this only reflects what the
/// pendant reports, it is not a measurement.
class PendantPreview extends StatefulWidget {
  final bool ionOn;
  final double width;
  const PendantPreview({super.key, this.ionOn = false, this.width = 84});

  @override
  State<PendantPreview> createState() => _PendantPreviewState();
}

class _PendantPreviewState extends State<PendantPreview> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    if (widget.ionOn) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant PendantPreview old) {
    super.didUpdateWidget(old);
    if (widget.ionOn && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.ionOn && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 84 wide x 117 tall body, plus room for the brushes and ion flow below.
    return SizedBox(
      width: widget.width,
      height: widget.width * 140 / 96,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _PendantPainter(ionOn: widget.ionOn, t: _c.value, accent: context.z.accent)),
      ),
    );
  }
}

class _PendantPainter extends CustomPainter {
  final bool ionOn;
  final double t;
  final Color accent;
  _PendantPainter({required this.ionOn, required this.t, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96, size.height / 140);
    // Body: 84 x 117 at (6, 4)
    const body = Rect.fromLTWH(6, 4, 84, 117);
    final shape = RRect.fromRectAndRadius(body, const Radius.elliptical(40, 46));

    // soft shadow
    canvas.drawRRect(
        shape.shift(const Offset(0, 2.5)),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));

    // USB-C (left side) and toggle (right side) stick out slightly
    canvas.drawRRect(RRect.fromLTRBR(3.5, 58, 7, 70, const Radius.circular(1.5)), Paint()..color = const Color(0xFF15181C));
    canvas.drawRRect(RRect.fromLTRBR(89, 60, 94, 66, const Radius.circular(1.5)), Paint()..color = const Color(0xFF8A8F96));
    canvas.drawRRect(RRect.fromLTRBR(92.5, 58.5, 95.5, 61.5, const Radius.circular(1.2)), Paint()..color = const Color(0xFFE8C33A));

    // domed shell: radial highlight up-left
    canvas.drawRRect(
        shape,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.45),
            radius: 0.95,
            colors: [Color(0xFF3A4048), Color(0xFF1C1F24), Color(0xFF0B0C0E)],
            stops: [0.0, 0.55, 1.0],
          ).createShader(body));
    canvas.drawRRect(
        shape,
        Paint()
          ..color = const Color(0xFF2F353C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    // specular glint on the dome
    canvas.drawOval(
        const Rect.fromLTWH(24, 14, 28, 12),
        Paint()
          ..color = const Color(0x22FFFFFF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

    // Raised ZEPHYRA name
    final tp = TextPainter(
      text: const TextSpan(
        text: 'ZEPHYRA',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
          color: Color(0xFFDCE3E8),
          shadows: [Shadow(color: Color(0xAA000000), offset: Offset(0.6, 0.9), blurRadius: 0.8)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(48 - tp.width / 2, 30 - tp.height / 2));

    // Four engraved slashes
    final groove = Paint()
      ..color = const Color(0xE6000000)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final lip = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final x = 30.0 + i * 11;
      canvas.drawLine(Offset(x, 86), Offset(x + 10, 62), groove);
      canvas.drawLine(Offset(x + 1.3, 86.6), Offset(x + 11.3, 62.6), lip);
    }

    // Two ion brushes at the bottom (11.5 mm apart)
    final brush = Paint()
      ..color = const Color(0xFF9AA3AD)
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    for (final cx in [42.25, 53.75]) {
      canvas.drawCircle(Offset(cx, 120.5), 3.4, Paint()..color = const Color(0xFF050607));
      for (var k = -3; k <= 3; k++) {
        canvas.drawLine(Offset(cx + k * 0.6, 120), Offset(cx + k * 1.3, 127), brush);
      }
    }

    // Ion flow (only while the pendant reports the ionizer on)
    if (ionOn) {
      for (final cx in [42.25, 53.75]) {
        for (var j = 0; j < 4; j++) {
          final p = (t + j / 4) % 1.0;
          final y = 128 + p * 11;
          final dx = sin((p + cx) * 6) * 2.2 * p;
          canvas.drawCircle(
              Offset(cx + dx, y), 0.9 + p * 0.8, Paint()..color = accent.withValues(alpha: (1 - p) * 0.75));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PendantPainter old) => old.t != t || old.ionOn != ionOn || old.accent != accent;
}

/// Static drawing of the sensor pod (rounded body, diagonal vents, status LED).
class PodPreview extends StatelessWidget {
  final double width;
  const PodPreview({super.key, this.width = 64});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: width, height: width * 120 / 90, child: CustomPaint(painter: _PodPainter()));
}

class _PodPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 90, size.height / 120);
    final body = RRect.fromLTRBR(5, 5, 85, 115, const Radius.circular(22));
    canvas.drawRRect(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A2E34), Color(0xFF0C0D0F)],
          ).createShader(const Rect.fromLTRB(5, 5, 85, 115)));
    canvas.drawRRect(
        body,
        Paint()
          ..color = const Color(0xFF2B3036)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    canvas.drawRRect(RRect.fromLTRBR(38, 16, 52, 19, const Radius.circular(1.5)), Paint()..color = const Color(0xFF5B97F5));
    final slot = Paint()
      ..color = const Color(0xBF000000)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(28, 86), const Offset(46, 68), slot);
    canvas.drawLine(const Offset(36, 92), const Offset(58, 70), slot);
    canvas.drawLine(const Offset(46, 96), const Offset(64, 78), slot);
    canvas.drawLine(const Offset(26, 74), const Offset(38, 62), slot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Battery percentage, time left and a colour bar (green / amber < 20 % / red < 10 %).
class BatteryStatus extends StatelessWidget {
  final int? percent;
  final String? timeLeft;
  final String extra;
  const BatteryStatus({super.key, required this.percent, this.timeLeft, this.extra = ''});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final p = percent;
    final c = p == null ? z.muted : (p < 10 ? z.bad : (p < 20 ? z.warn : z.good));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(
        p == null
            ? TextSpan(text: 'Battery unknown', style: TextStyle(color: z.muted))
            : TextSpan(children: [
                TextSpan(text: 'Battery ', style: TextStyle(color: z.muted)),
                TextSpan(text: '$p%', style: TextStyle(color: c, fontWeight: FontWeight.w700)),
                if (timeLeft != null) TextSpan(text: ' · ~$timeLeft left', style: TextStyle(color: z.muted)),
                if (extra.isNotEmpty) TextSpan(text: extra, style: TextStyle(color: z.muted)),
              ]),
        style: const TextStyle(fontSize: ZType.label, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: (p ?? 0) / 100,
          minHeight: 8,
          color: c,
          backgroundColor: z.line,
        ),
      ),
    ]);
  }
}
