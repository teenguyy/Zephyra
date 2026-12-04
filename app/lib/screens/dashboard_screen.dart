import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../ble_service.dart';
import '../data_hub.dart';
import '../models.dart';
import '../theme.dart';
import 'pod_reading_card.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  final DataHub hub;
  final BleService ble;
  final VoidCallback? onOpenDevices;
  const DashboardScreen({super.key, required this.hub, required this.ble, this.onOpenDevices});

  Future<void> _refresh() async {
    Haptics.tap();
    if (hub.demo) {
      hub.demoRefresh();
      await Future<void>.delayed(const Duration(milliseconds: 400));
    } else if (hub.podLink == LinkState.connected) {
      await hub.readPodNow(); // ask the pod for a fresh reading
    } else {
      await ble.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) {
        // Live mode with no pod: show "not connected" instead of old or loading values.
        final offline = !hub.demo && hub.podLink != LinkState.connected;
        final r = offline ? null : hub.latest;
        final waiting = r == null;
        final level = hub.levelFor(r?.dustIndex);
        final feels = Derived.feelsLikeC(r?.tempC, r?.humidity);
        final dew = Derived.dewPointC(r?.tempC, r?.humidity);

        return RefreshIndicator(
          onRefresh: _refresh,
          color: z.accent,
          backgroundColor: z.card,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: ZSpace.page,
            children: [
              _Header(hub: hub),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: Column(children: [
                  if (hub.alertActive) ...[
                    const SizedBox(height: 12),
                    _Banner(
                      color: z.bad,
                      icon: Icons.warning_amber_rounded,
                      text: 'Dust has been high for over a minute. Consider moving to cleaner air.',
                      onDismiss: hub.dismissAlert,
                    ),
                  ],
                  if (hub.autoMessage != null) ...[
                    const SizedBox(height: 12),
                    _Banner(
                      color: z.warn,
                      icon: Icons.lock_clock,
                      text: hub.autoMessage!,
                      onDismiss: hub.dismissAutoMessage,
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: waiting
                    ? (offline
                        ? _OfflineGaugeCard(key: const ValueKey('off'), hub: hub, onConnect: onOpenDevices)
                        : const _GaugeSkeleton(key: ValueKey('sk')))
                    : _GaugeCard(key: const ValueKey('gauge'), hub: hub, reading: r, level: level),
              ),
              const SizedBox(height: 12),
              PodReadingCard(hub: hub, onConnect: onOpenDevices),
              const SectionTitle('Environment · DHT11'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: waiting
                    ? (offline
                        ? const [
                            StatTile(label: 'Temperature', value: '--', icon: Icons.thermostat),
                            StatTile(label: 'Humidity', value: '--', icon: Icons.water_drop_outlined),
                            StatTile(label: 'Feels like', value: '--', icon: Icons.wb_sunny_outlined),
                            StatTile(label: 'Dew point', value: '--', icon: Icons.grain),
                            StatTile(label: 'Comfort', value: '--', icon: Icons.self_improvement),
                            StatTile(label: 'Pod battery', value: '--', icon: Icons.battery_unknown),
                          ]
                        : [for (var i = 0; i < 6; i++) const Skeleton(height: 90, radius: ZSpace.radius)])
                    : [
                        StatTile(
                            label: 'Temperature',
                            number: hub.displayTemp(r.tempC),
                            decimals: 1,
                            unit: hub.tempUnit,
                            icon: Icons.thermostat,
                            color: z.warn),
                        StatTile(
                            label: 'Humidity',
                            number: r.humidity,
                            unit: '%',
                            icon: Icons.water_drop_outlined,
                            color: z.info),
                        StatTile(
                            label: 'Feels like',
                            number: hub.displayTemp(feels),
                            decimals: 1,
                            unit: hub.tempUnit,
                            icon: Icons.wb_sunny_outlined,
                            color: z.warn),
                        StatTile(
                            label: 'Dew point',
                            number: hub.displayTemp(dew),
                            decimals: 1,
                            unit: hub.tempUnit,
                            icon: Icons.grain),
                        StatTile(
                            label: 'Comfort',
                            value: Derived.comfort(r.humidity),
                            icon: Icons.self_improvement,
                            color: z.good),
                        StatTile(
                            label: 'Pod battery',
                            number: hub.podBattery?.toDouble(),
                            unit: '%',
                            icon: Icons.battery_5_bar,
                            color: z.good),
                      ],
              ),
              const SectionTitle('Pendant'),
              _PendantCard(hub: hub, ble: ble),
              const SizedBox(height: 18),
              Text(
                'Dust readings are indicative and uncalibrated. They are not certified PM2.5 or AQI values.',
                textAlign: TextAlign.center,
                style: TextStyle(color: z.muted, fontSize: ZType.tiny),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final DataHub hub;
  const _Header({required this.hub});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final live = hub.podLink == LinkState.connected;
    final (label, color) = hub.demo
        ? ('Demo data', z.warn)
        : live
            ? ('Live', z.good)
            : ('Pod not connected', z.muted);
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ShaderMask(
            shaderCallback: (b) => LinearGradient(colors: [z.text, z.text, z.warn]).createShader(b),
            child: Text('ZEPHYRA',
                style: zDisplay(const TextStyle(
                    color: Colors.white, fontSize: ZType.title, fontWeight: FontWeight.w700, letterSpacing: 5))),
          ),
          Text('Breathe Beyond Limits', style: TextStyle(color: z.muted, fontSize: ZType.label)),
        ]),
      ),
      Pill(label, color: color),
    ]);
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  final VoidCallback onDismiss;
  const _Banner({required this.color, required this.icon, required this.text, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: fade(color, 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fade(color, 0.45)),
      ),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: z.text))),
        IconButton(
            onPressed: () {
              Haptics.tap();
              onDismiss();
            },
            icon: Icon(Icons.close, color: z.muted)),
      ]),
    );
  }
}

/// Shown in live mode when the pod is not connected: a zeroed, greyed gauge.
class _OfflineGaugeCard extends StatelessWidget {
  final DataHub hub;
  final VoidCallback? onConnect;
  const _OfflineGaugeCard({super.key, required this.hub, this.onConnect});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ZCard(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(children: [
        SizedBox(
          width: 230,
          height: 230,
          child: CustomPaint(
            painter: GaugePainter(
              value: 0,
              max: max(150.0, hub.alertThreshold * 1.6),
              threshold: hub.alertThreshold,
              color: z.muted,
              track: z.line,
              tick: fade(z.muted, 0.5),
            ),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('0',
                    style: TextStyle(color: fade(z.muted, 0.7), fontSize: ZType.display, fontWeight: FontWeight.w300)),
                Text('dust index', style: TextStyle(color: z.muted, fontSize: ZType.label)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: fade(z.muted, 0.14), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.bluetooth_disabled, size: 14, color: z.muted),
                    const SizedBox(width: 4),
                    Text('Not connected', style: TextStyle(color: z.muted, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('ZEPHYRA pod not connected',
            style: TextStyle(color: z.text, fontWeight: FontWeight.w700, fontSize: ZType.body)),
        const SizedBox(height: 4),
        Text('Switch the pod on and connect it to see live readings.',
            textAlign: TextAlign.center, style: TextStyle(color: z.muted, fontSize: ZType.caption)),
        if (onConnect != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Haptics.tap();
              onConnect!();
            },
            icon: const Icon(Icons.bluetooth_searching),
            label: const Text('Connect pod'),
          ),
        ],
      ]),
    );
  }
}

class _GaugeSkeleton extends StatelessWidget {
  const _GaugeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ZCard(
        padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(children: [
          Skeleton(width: 230, height: 230, radius: 115),
          SizedBox(height: 12),
          Skeleton(width: 160, height: 12),
        ]),
      );
}

class _GaugeCard extends StatelessWidget {
  final DataHub hub;
  final Reading reading;
  final DustLevel level;
  const _GaugeCard({super.key, required this.hub, required this.reading, required this.level});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final target = z.level(level.index);
    final gaugeMax = max(150.0, hub.alertThreshold * 1.6);
    final trend = hub.dustTrend;
    return ZCard(
      tint: level == DustLevel.high ? z.bad : null,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(children: [
        // Colour fades between levels; value tweens over ~600 ms.
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: target),
          duration: const Duration(milliseconds: 600),
          builder: (context, color, _) => TweenAnimationBuilder<double>(
            tween: Tween(end: reading.dustIndex ?? 0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => SizedBox(
              width: 230,
              height: 230,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: GaugePainter(
                    value: reading.dustIndex == null ? null : v,
                    max: gaugeMax,
                    threshold: hub.alertThreshold,
                    color: color ?? target,
                    track: z.line,
                    tick: z.bad,
                  ),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(reading.dustIndex == null ? '--' : v.toStringAsFixed(0),
                          style: TextStyle(
                              color: z.text,
                              fontSize: ZType.display,
                              fontWeight: FontWeight.w300,
                              fontFeatures: const [FontFeature.tabularFigures()])),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('dust index', style: TextStyle(color: z.muted, fontSize: ZType.label)),
                        if (trend != 0) ...[
                          const SizedBox(width: 4),
                          Icon(trend > 0 ? Icons.trending_up : Icons.trending_down, size: 15, color: z.muted),
                        ],
                      ]),
                      Text('uncalibrated', style: TextStyle(color: fade(z.muted, 0.8), fontSize: ZType.tiny)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: fade(color ?? target, 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(level.label,
                            style: TextStyle(color: color ?? target, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          reading.dustMv == null ? 'Waiting for the sensor pod…' : 'GP2Y1014AU0F · ${reading.dustMv} mV',
          style: TextStyle(color: z.muted, fontSize: ZType.caption),
        ),
      ]),
    );
  }
}

class _PendantCard extends StatelessWidget {
  final DataHub hub;
  final BleService ble;
  const _PendantCard({required this.hub, required this.ble});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final connected = hub.pendantLink == LinkState.connected;
    final locked = hub.ion == IonState.lockedOut;
    final on = hub.ion == IonState.on;
    final iconColor = on ? z.accent : z.muted;
    final status = !connected
        ? 'Not connected'
        : switch (hub.ion) {
            IonState.on => 'Ionizer on${hub.ionMinutesLeft != null ? ' · ${hub.ionMinutesLeft} min left' : ''}',
            IonState.off => 'Ionizer off',
            IonState.lockedOut => 'Ionizer locked (wearable mode)',
            IonState.unknown => 'Status unknown',
          };

    return ZCard(
      tint: on ? z.accent : null,
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fade(iconColor, 0.15),
          ),
          child: Icon(Icons.blur_on, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('ZEPHYRA Pendant', style: TextStyle(color: z.text, fontWeight: FontWeight.w600)),
              if (hub.autoRunning) ...[
                const SizedBox(width: 8),
                Pill('Auto', color: z.accent, icon: Icons.auto_mode),
              ],
            ]),
            const SizedBox(height: 2),
            Text(status, style: TextStyle(color: z.muted, fontSize: ZType.label)),
            if (hub.pendantBattery != null)
              Text('Battery ${hub.pendantBattery}%', style: TextStyle(color: z.muted, fontSize: ZType.label)),
          ]),
        ),
        Switch(
          value: on,
          onChanged: (!connected || locked)
              ? null
              : (v) async {
                  Haptics.toggle();
                  if (v) {
                    final ok = await _confirm(context);
                    if (ok != true) return;
                  }
                  final sent = await ble.setIonizer(v, 10);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(sent
                          ? (v ? 'Ionizer ON (pendant confirmed). Auto-off in 10 min.' : 'Ionizer OFF.')
                          : (ble.lastError ?? 'The pendant did not confirm. Try again.'))));
                },
        ),
      ]),
    );
  }

  Future<bool?> _confirm(BuildContext context) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Switch the ionizer on?'),
          content: const Text(
              'Bench demo only. Do not run it while the pendant is worn or near anyone\'s face '
              'until ozone has been measured. It switches off by itself after 10 minutes.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Switch on')),
          ],
        ),
      );
}

/// Dust gauge. All colours are passed in from the active theme.
class GaugePainter extends CustomPainter {
  final double? value;
  final double max;
  final double threshold;
  final Color color;
  final Color track;
  final Color tick;
  GaugePainter({
    required this.value,
    required this.max,
    required this.threshold,
    required this.color,
    required this.track,
    required this.tick,
  });

  static const _start = pi * 0.75; // 135 deg
  static const _sweep = pi * 1.5; // 270 deg

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 12;
    final rect = Rect.fromCircle(center: c, radius: radius);

    canvas.drawArc(
        rect,
        _start,
        _sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..color = track);

    final v = value;
    if (v != null) {
      final frac = (v / max).clamp(0.0, 1.0);
      if (frac > 0) {
        final sweep = _sweep * frac;
        final arc = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: 0,
            endAngle: 2 * pi,
            colors: [fade(color, 0.55), color, color],
            stops: [0, sweep / (2 * pi), 1],
            transform: const GradientRotation(_start),
          ).createShader(rect);
        canvas.drawArc(rect, _start, sweep, false, arc);
      }
    }

    // threshold tick
    final a = _start + _sweep * (threshold / max).clamp(0.0, 1.0);
    final p1 = c + Offset(cos(a), sin(a)) * (radius - 12);
    final p2 = c + Offset(cos(a), sin(a)) * (radius + 12);
    canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = tick
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant GaugePainter old) =>
      old.value != value ||
      old.max != max ||
      old.threshold != threshold ||
      old.color != color ||
      old.track != track ||
      old.tick != tick;
}
