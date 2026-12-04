import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../zephyra_logo.dart';
import 'widgets.dart';

/// First-launch welcome: an animated logo reveal, then four short pages that
/// explain the pod, the pendant, the app and the safety rules. Shown once;
/// can be replayed from Settings.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

// Brand colours taken from the ZEPHYRA logo.
// Website brand colours (amber + teal) instead of the old blue wave palette.
const _deep = Color(0xFFB97D1C);
const _mid = Color(0xFFE9AF45);
const _light = Color(0xFF26B8A9);
const _navy = Color(0xFF1B1E20);
const _dust = Color(0xFFC9A46A);

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final _pages = PageController();
  int _page = 0;
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();

  static const _count = 5;

  @override
  void dispose() {
    _pages.dispose();
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  void _next() {
    Haptics.tap();
    if (_page == _count - 1) {
      widget.onDone();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final last = _page == _count - 1;
    return Scaffold(
      backgroundColor: z.bg,
      body: Stack(children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _AirPainter(_loop, dark ? _light : _mid)),
          ),
        ),
        SafeArea(
          child: Column(children: [
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: AnimatedOpacity(
                  opacity: last ? 0 : 1,
                  duration: const Duration(milliseconds: 250),
                  child: TextButton(
                    onPressed: last ? null : widget.onDone,
                    child: Text('Skip', style: TextStyle(color: z.muted)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) {
                  Haptics.toggle();
                  setState(() => _page = i);
                },
                children: [
                  _IntroPage(intro: _intro, loop: _loop),
                  _FeaturePage(
                    loop: _loop,
                    active: _page == 1,
                    painter: (t) => _PodPainter(t, dark),
                    title: 'Senses the air near you',
                    body: 'Clip the pod on your collar or bag strap. It measures a dust index, '
                        'temperature and humidity and sends them to your phone.',
                  ),
                  _FeaturePage(
                    loop: _loop,
                    active: _page == 2,
                    painter: (t) => _IonPainter(t, dark),
                    title: 'Releases ions on demand',
                    body: 'The pendant runs its sealed ion module for a set time: from the app, '
                        'or automatically when dust stays high.',
                  ),
                  _FeaturePage(
                    loop: _loop,
                    active: _page == 3,
                    painter: (t) => _ControlPainter(t, dark),
                    title: 'You stay in control',
                    body: 'Alerts, auto-on and how often the pod reads are all in Settings. '
                        'Tap “Read now” any time for a fresh reading.',
                  ),
                  _FeaturePage(
                    loop: _loop,
                    active: _page == 4,
                    painter: (t) => _SafetyPainter(t, dark),
                    title: 'Built with safety first',
                    bullets: const [
                      'Starts OFF every time it powers up',
                      'Runs 30 min at most, then stops by itself',
                      'Locked until the BENCH jumper is fitted',
                      'Measure ozone before wearing it near your face',
                    ],
                    footnote: 'The dust index is indicative, not PM2.5 or AQI. '
                        'ZEPHYRA is not a medical device.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Row(children: [
                for (var i = 0; i < _count; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(right: 6),
                    width: i == _page ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _page ? (dark ? _light : _deep) : z.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: dark ? _mid : _deep,
                    foregroundColor: dark ? const Color(0xFF1C1405) : Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(last ? 'Get started' : 'Next', key: ValueKey(last)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ intro page
class _IntroPage extends StatelessWidget {
  final AnimationController intro;
  final AnimationController loop;
  const _IntroPage({required this.intro, required this.loop});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const word = 'ZEPHYRA';
    return AnimatedBuilder(
      animation: Listenable.merge([intro, loop]),
      builder: (context, _) {
        final t = intro.value;
        double seg(double a, double b) => Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
        final float = math.sin(loop.value * 2 * math.pi) * 6;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.translate(
              offset: Offset(0, float),
              child: Opacity(
                opacity: seg(0.0, 0.2),
                // New logo: the ring sweeps in while turning into place, then the Z
                // draws itself; afterwards it gently sways and the glow breathes.
                child: ZephyraLogo(
                  size: 180,
                  ring: seg(0.0, 0.5),
                  mark: seg(0.32, 0.68),
                  spin: (1 - seg(0.0, 0.6)) * -1.4 + math.sin(loop.value * 2 * math.pi) * 0.10,
                  glow: seg(0.3, 0.8) * (0.7 + 0.3 * math.sin(loop.value * 2 * math.pi)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < word.length; i++)
                Builder(builder: (context) {
                  final p = seg(0.35 + i * 0.05, 0.6 + i * 0.05);
                  return Opacity(
                    opacity: p,
                    child: Transform.translate(
                      offset: Offset(0, (1 - p) * 18),
                      child: Text(word[i],
                          style: zDisplay(TextStyle(
                            color: dark ? const Color(0xFFF5F5F2) : _navy,
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 7,
                          ))),
                    ),
                  );
                }),
            ]),
            const SizedBox(height: 6),
            Opacity(
              opacity: seg(0.7, 0.95),
              child: Text('BREATHE BEYOND LIMITS',
                  style: TextStyle(
                    color: dark ? _light : _mid,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3,
                  )),
            ),
            const SizedBox(height: 28),
            Opacity(
              opacity: seg(0.82, 1.0),
              child: Text(
                'Your personal air companion: a sensor pod, an ion pendant and this app, working together.',
                textAlign: TextAlign.center,
                style: TextStyle(color: z.muted, fontSize: ZType.body, height: 1.45),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ feature page
class _FeaturePage extends StatelessWidget {
  final AnimationController loop;
  final bool active;
  final CustomPainter Function(double t) painter;
  final String title;
  final String? body;
  final List<String> bullets;
  final String? footnote;
  const _FeaturePage({
    required this.loop,
    required this.active,
    required this.painter,
    required this.title,
    this.body,
    this.bullets = const [],
    this.footnote,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: active ? 1 : 0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, a, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Transform.scale(
              scale: 0.9 + 0.1 * a,
              child: SizedBox(
                width: 280,
                height: 240,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: loop,
                    builder: (context, _) => CustomPaint(painter: painter(loop.value)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Opacity(
            opacity: a,
            child: Transform.translate(
              offset: Offset(0, (1 - a) * 16),
              child: Text(title,
                  style: TextStyle(color: z.text, fontSize: ZType.title, fontWeight: FontWeight.w800, height: 1.15)),
            ),
          ),
          const SizedBox(height: 10),
          if (body != null)
            Opacity(
              opacity: a,
              child: Text(body!, style: TextStyle(color: z.muted, fontSize: ZType.body, height: 1.45)),
            ),
          for (var i = 0; i < bullets.length; i++)
            Builder(builder: (context) {
              final p = ((a - i * 0.12) / 0.6).clamp(0.0, 1.0);
              return Opacity(
                opacity: p,
                child: Transform.translate(
                  offset: Offset((1 - p) * 20, 0),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.check_circle, size: 18, color: dark ? _light : _mid),
                      const SizedBox(width: 10),
                      Expanded(child: Text(bullets[i], style: TextStyle(color: z.text, fontSize: ZType.body))),
                    ]),
                  ),
                ),
              );
            }),
          if (footnote != null) ...[
            const SizedBox(height: 6),
            Opacity(
              opacity: a,
              child: Text(footnote!, style: TextStyle(color: z.muted, fontSize: ZType.caption, height: 1.4)),
            ),
          ],
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ painters
double _wave(double t, double phase) => math.sin((t + phase) * 2 * math.pi);

/// Soft flowing air streaks behind every page.
class _AirPainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  _AirPainter(this.anim, this.color) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (var k = 0; k < 4; k++) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = color.withAlpha(22 + k * 6);
      final path = Path();
      final y0 = size.height * (0.12 + k * 0.24);
      for (var x = 0.0; x <= size.width; x += 8) {
        final y = y0 + math.sin(x / size.width * 2 * math.pi * 1.2 + (t + k * 0.21) * 2 * math.pi) * 18;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_AirPainter old) => old.color != color;
}

void _rrect(Canvas c, Rect r, double radius, Color fill, {Color? stroke}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  c.drawRRect(rr, Paint()..color = fill);
  if (stroke != null) {
    c.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = stroke);
  }
}

/// Dust drifting into the pod; the pod blinks and sends readings out.
class _PodPainter extends CustomPainter {
  final double t;
  final bool dark;
  _PodPainter(this.t, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.58, size.height * 0.5);
    final body = Rect.fromCenter(center: c, width: 120, height: 76);
    // dust particles flowing toward the air hole
    final hole = c + const Offset(-24, 0);
    for (var i = 0; i < 18; i++) {
      final ph = (t * 1.5 + i / 18) % 1.0;
      final start = Offset(8, size.height * (0.15 + (i * 37 % 70) / 100));
      final p = Offset.lerp(start, hole, Curves.easeIn.transform(ph))!;
      canvas.drawCircle(p, 2.2 + (i % 3), Paint()..color = _dust.withAlpha((200 * (1 - ph)).round()));
    }
    _rrect(canvas, body, 18, dark ? const Color(0xFF15181D) : const Color(0xFF1E2228),
        stroke: dark ? const Color(0xFF3A4350) : const Color(0xFF2E3640));
    canvas.drawCircle(hole, 11, Paint()..color = Colors.black);
    canvas.drawCircle(hole, 11, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _mid);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(c.dx + 8 + i * 9, c.dy - 16, 4, 32), const Radius.circular(2)),
          Paint()..color = Colors.black);
    }
    final blink = (t * 4 % 1.0) < 0.5;
    canvas.drawCircle(c + const Offset(44, -24), 4, Paint()..color = blink ? const Color(0xFF31E58A) : const Color(0xFF1C5A3A));
    // signal arcs
    for (var k = 0; k < 3; k++) {
      final ph = (t * 2 + k / 3) % 1.0;
      canvas.drawArc(
        Rect.fromCircle(center: c + const Offset(60, -30), radius: 12 + ph * 34),
        -0.9,
        1.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = _mid.withAlpha((230 * (1 - ph)).round()),
      );
    }
  }

  @override
  bool shouldRepaint(_PodPainter old) => old.t != t || old.dark != dark;
}

/// The pendant on its chain, glowing and releasing ions.
class _IonPainter extends CustomPainter {
  final double t;
  final bool dark;
  _IonPainter(this.t, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.42);
    // chain
    final chain = Path()
      ..moveTo(c.dx - 70, 0)
      ..quadraticBezierTo(c.dx - 20, c.dy - 40, c.dx, c.dy - 52)
      ..quadraticBezierTo(c.dx + 20, c.dy - 40, c.dx + 70, 0);
    canvas.drawPath(chain, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = dark ? const Color(0xFF6B7380) : const Color(0xFF9AA3AE));
    // glow
    final pulse = 0.5 + 0.5 * _wave(t * 2, 0);
    canvas.drawCircle(
        c + const Offset(0, 30),
        70 + pulse * 10,
        Paint()
          ..shader = RadialGradient(colors: [_light.withAlpha(90), _light.withAlpha(0)])
              .createShader(Rect.fromCircle(center: c + const Offset(0, 30), radius: 80)));
    // ions
    for (var i = 0; i < 16; i++) {
      final ph = (t * 1.2 + i / 16) % 1.0;
      final ang = math.pi / 2 + (i - 7.5) / 7.5 * 0.9;
      final r = 40 + ph * 95;
      final p = c + Offset(math.cos(ang) * r * 0.9, 34 + math.sin(ang) * r * 0.6);
      final a = (255 * (1 - ph)).round();
      canvas.drawCircle(p, 6, Paint()..color = _mid.withAlpha(a));
      canvas.drawLine(p - const Offset(3, 0), p + const Offset(3, 0), Paint()
        ..strokeWidth = 1.8
        ..color = Colors.white.withAlpha(a));
    }
    // pendant
    final body = Rect.fromCenter(center: c, width: 64, height: 96);
    _rrect(canvas, body, 24, const Color(0xFF0E0F12), stroke: _mid);
    for (var i = -2; i <= 2; i++) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(c.dx + i * 8 - 1.5, c.dy + 22, 3, 16), const Radius.circular(1.5)),
          Paint()..color = _deep);
    }
    canvas.drawCircle(c + const Offset(14, -26), 4, Paint()..color = const Color(0xFF31E58A));
    canvas.drawCircle(c + const Offset(0, -52), 6, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF6B7380));
  }

  @override
  bool shouldRepaint(_IonPainter old) => old.t != t || old.dark != dark;
}

/// Phone talking to pod and pendant over Bluetooth; the switch flips on/off.
class _ControlPainter extends CustomPainter {
  final double t;
  final bool dark;
  _ControlPainter(this.t, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final phone = Rect.fromLTWH(26, 20, 100, 196);
    _rrect(canvas, phone, 20, dark ? const Color(0xFF16181C) : Colors.white,
        stroke: dark ? const Color(0xFF3A4350) : const Color(0xFFD5DAE1));
    // mini gauge
    final gc = Offset(phone.center.dx, 78);
    canvas.drawArc(Rect.fromCircle(center: gc, radius: 28), math.pi * 0.75, math.pi * 1.5, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = dark ? const Color(0xFF262A30) : const Color(0xFFE4E7EC));
    canvas.drawArc(Rect.fromCircle(center: gc, radius: 28), math.pi * 0.75, math.pi * 1.5 * (0.35 + 0.25 * _wave(t, 0)),
        false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = _mid);
    // switch
    final on = (t % 1.0) > 0.5;
    final sw = Rect.fromLTWH(phone.left + 26, 140, 48, 26);
    _rrect(canvas, sw, 13, on ? _mid : (dark ? const Color(0xFF3A4350) : const Color(0xFFCBD2DA)));
    canvas.drawCircle(Offset(on ? sw.right - 13 : sw.left + 13, sw.center.dy), 10, Paint()..color = Colors.white);
    // devices
    final pod = Offset(size.width - 52, 60);
    final pen = Offset(size.width - 52, 172);
    _rrect(canvas, Rect.fromCenter(center: pod, width: 54, height: 34), 9, const Color(0xFF1E2228));
    canvas.drawCircle(pod - const Offset(10, 0), 6, Paint()..color = Colors.black);
    _rrect(canvas, Rect.fromCenter(center: pen, width: 34, height: 52), 13, const Color(0xFF0E0F12),
        stroke: on ? _light : const Color(0xFF3A4350));
    // bluetooth packets
    final ant = Offset(phone.right - 6, 60);
    for (final target in [pod, pen]) {
      for (var k = 0; k < 3; k++) {
        final ph = (t * 2 + k / 3) % 1.0;
        final from = target == pod ? target : ant;
        final to = target == pod ? ant : target;
        final mid = Offset((from.dx + to.dx) / 2, math.min(from.dy, to.dy) - 26);
        final q = 1 - ph;
        final p = Offset(
          q * q * from.dx + 2 * q * ph * mid.dx + ph * ph * to.dx,
          q * q * from.dy + 2 * q * ph * mid.dy + ph * ph * to.dy,
        );
        canvas.drawCircle(p, 4, Paint()..color = (target == pod ? _dust : _mid).withAlpha(220));
      }
    }
  }

  @override
  bool shouldRepaint(_ControlPainter old) => old.t != t || old.dark != dark;
}

/// A shield whose tick draws itself, with a slow rotating ring.
class _SafetyPainter extends CustomPainter {
  final double t;
  final bool dark;
  _SafetyPainter(this.t, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    // rotating dashed ring
    for (var i = 0; i < 24; i++) {
      final a = i / 24 * 2 * math.pi + t * 2 * math.pi * 0.5;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * 100;
      final p2 = c + Offset(math.cos(a), math.sin(a)) * 108;
      canvas.drawLine(p1, p2, Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = _light.withAlpha(i.isEven ? 160 : 60));
    }
    // shield
    final s = Path()
      ..moveTo(c.dx, c.dy - 74)
      ..lineTo(c.dx + 58, c.dy - 50)
      ..quadraticBezierTo(c.dx + 58, c.dy + 30, c.dx, c.dy + 76)
      ..quadraticBezierTo(c.dx - 58, c.dy + 30, c.dx - 58, c.dy - 50)
      ..close();
    canvas.drawPath(
        s,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_mid, _deep])
              .createShader(Rect.fromCenter(center: c, width: 120, height: 150)));
    // tick that draws itself, holds, then repeats
    final prog = ((t * 1.5) % 1.0 / 0.5).clamp(0.0, 1.0);
    final tick = Path()
      ..moveTo(c.dx - 26, c.dy + 2)
      ..lineTo(c.dx - 6, c.dy + 22)
      ..lineTo(c.dx + 30, c.dy - 18);
    for (final m in tick.computeMetrics()) {
      canvas.drawPath(
          m.extractPath(0, m.length * Curves.easeOutCubic.transform(prog)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_SafetyPainter old) => old.t != t || old.dark != dark;
}
