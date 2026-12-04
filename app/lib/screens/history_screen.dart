import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data_hub.dart';
import '../models.dart';
import '../theme.dart';
import 'widgets.dart';

enum Metric { dust, temperature, humidity }

class HistoryScreen extends StatefulWidget {
  final DataHub hub;
  const HistoryScreen({super.key, required this.hub});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Metric _metric = Metric.dust;
  int _hours = 6;

  double? _valueOf(Reading r) => switch (_metric) {
        Metric.dust => r.dustIndex,
        Metric.temperature => widget.hub.displayTemp(r.tempC),
        Metric.humidity => r.humidity,
      };

  String get _unit => switch (_metric) {
        Metric.dust => 'index',
        Metric.temperature => widget.hub.tempUnit,
        Metric.humidity => '%',
      };

  Color _color(ZPalette z) => switch (_metric) {
        Metric.dust => z.accent,
        Metric.temperature => z.warn,
        Metric.humidity => z.info,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.hub,
      builder: (context, _) {
        final z = context.z;
        final color = _color(z);
        final cutoff = DateTime.now().subtract(Duration(hours: _hours));
        final pts = <(DateTime, double)>[];
        for (final r in widget.hub.history) {
          final v = _valueOf(r);
          if (v != null && r.time.isAfter(cutoff)) pts.add((r.time, v));
        }
        final values = pts.map((p) => p.$2).toList();
        final minV = values.isEmpty ? null : values.reduce(min);
        final maxV = values.isEmpty ? null : values.reduce(max);
        final avgV = values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: ZSpace.page,
          children: [
            const PageTitle('History'),
            const SizedBox(height: 16),
            SegmentedButton<Metric>(
              segments: const [
                ButtonSegment(value: Metric.dust, label: Text('Dust'), icon: Icon(Icons.air)),
                ButtonSegment(value: Metric.temperature, label: Text('Temp'), icon: Icon(Icons.thermostat)),
                ButtonSegment(value: Metric.humidity, label: Text('Humidity'), icon: Icon(Icons.water_drop)),
              ],
              selected: {_metric},
              onSelectionChanged: (s) {
                Haptics.toggle();
                setState(() => _metric = s.first);
              },
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('1 h')),
                ButtonSegment(value: 6, label: Text('6 h')),
                ButtonSegment(value: 24, label: Text('24 h')),
              ],
              selected: {_hours},
              onSelectionChanged: (s) {
                Haptics.toggle();
                setState(() => _hours = s.first);
              },
            ),
            const SizedBox(height: 16),
            ZCard(
              padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
              child: SizedBox(
                height: 240,
                child: pts.length < 2
                    ? Center(child: Text('Not enough data yet', style: TextStyle(color: z.muted)))
                    : RepaintBoundary(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: LineChartPainter(
                            points: decimate(pts, 240),
                            from: cutoff,
                            to: DateTime.now(),
                            color: color,
                            grid: z.line,
                            label: z.muted,
                            thresholdColor: z.bad,
                            threshold: _metric == Metric.dust ? widget.hub.alertThreshold : null,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                    child: StatTile(
                        label: 'Min', number: minV, decimals: _decimals, unit: _unit, icon: Icons.south, color: color)),
                const SizedBox(width: 12),
                Expanded(
                    child: StatTile(
                        label: 'Average',
                        number: avgV,
                        decimals: _decimals,
                        unit: _unit,
                        icon: Icons.drag_handle,
                        color: color)),
                const SizedBox(width: 12),
                Expanded(
                    child: StatTile(
                        label: 'Max', number: maxV, decimals: _decimals, unit: _unit, icon: Icons.north, color: color)),
              ]),
            ),
            if (_metric == Metric.dust) ...[
              const SizedBox(height: 8),
              Text('Dust index is uncalibrated.',
                  textAlign: TextAlign.center, style: TextStyle(color: z.muted, fontSize: ZType.tiny)),
            ],
            const SizedBox(height: 12),
            Text('${pts.length} readings · one saved every 30 s · kept for 24 h',
                textAlign: TextAlign.center, style: TextStyle(color: z.muted, fontSize: ZType.caption)),
          ],
        );
      },
    );
  }

  int get _decimals => _metric == Metric.dust ? 0 : 1;
}

/// Reduces a long series to at most [maxPoints] by averaging time buckets,
/// so a 24 h chart (2880 readings) draws as cheaply as a 1 h one.
List<(DateTime, double)> decimate(List<(DateTime, double)> pts, int maxPoints) {
  if (pts.length <= maxPoints) return pts;
  final out = <(DateTime, double)>[];
  final per = pts.length / maxPoints;
  for (var i = 0; i < maxPoints; i++) {
    final a = (i * per).floor(), b = min(pts.length, ((i + 1) * per).floor());
    if (b <= a) continue;
    var sum = 0.0;
    for (var j = a; j < b; j++) {
      sum += pts[j].$2;
    }
    out.add((pts[(a + b) ~/ 2].$1, sum / (b - a)));
  }
  return out;
}

/// History line chart. All colours come from the active theme.
/// Points are already in display units (°F when that setting is on), so the
/// axis labels follow the unit automatically.
class LineChartPainter extends CustomPainter {
  final List<(DateTime, double)> points;
  final DateTime from, to;
  final Color color, grid, label, thresholdColor;
  final double? threshold;
  LineChartPainter({
    required this.points,
    required this.from,
    required this.to,
    required this.color,
    required this.grid,
    required this.label,
    required this.thresholdColor,
    this.threshold,
  });

  static const _left = 40.0, _bottom = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.$2);
    var lo = values.reduce(min), hi = values.reduce(max);
    if (threshold != null) hi = max(hi, threshold!);
    final pad = max((hi - lo) * 0.1, 1.0);
    lo -= pad;
    hi += pad;

    final w = size.width - _left, h = size.height - _bottom;
    final span = to.difference(from).inMilliseconds.toDouble();
    double x(DateTime t) => _left + (t.difference(from).inMilliseconds / span).clamp(0.0, 1.0) * w;
    double y(double v) => h - (v - lo) / (hi - lo) * h;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final style = TextStyle(color: label, fontSize: 10);
    for (var i = 0; i <= 4; i++) {
      final v = lo + (hi - lo) * i / 4;
      final yy = y(v);
      canvas.drawLine(Offset(_left, yy), Offset(size.width, yy), gridPaint);
      _text(canvas, v.toStringAsFixed(0), Offset(0, yy - 6), style);
    }
    for (var i = 0; i <= 3; i++) {
      final t = from.add(Duration(milliseconds: (span * i / 3).round()));
      final label = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      _text(canvas, label, Offset(_left + w * i / 3 - (i == 3 ? 28 : i == 0 ? 0 : 14), h + 6), style);
    }

    if (threshold != null) {
      final ty = y(threshold!);
      final dash = Paint()
        ..color = thresholdColor
        ..strokeWidth = 1.2;
      for (double xx = _left; xx < size.width; xx += 8) {
        canvas.drawLine(Offset(xx, ty), Offset(min(xx + 4, size.width), ty), dash);
      }
    }

    final path = Path()..moveTo(x(points.first.$1), y(points.first.$2));
    for (final p in points.skip(1)) {
      path.lineTo(x(p.$1), y(p.$2));
    }
    final fill = Path.from(path)
      ..lineTo(x(points.last.$1), h)
      ..lineTo(x(points.first.$1), h)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [fade(color, 0.28), fade(color, 0.0)],
          ).createShader(Rect.fromLTWH(_left, 0, w, h)));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  void _text(Canvas canvas, String s, Offset at, TextStyle style) {
    final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant LineChartPainter old) => true;
}
