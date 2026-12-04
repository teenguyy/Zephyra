import 'package:material_ui/material_ui.dart';

import '../automation.dart';
import '../data_hub.dart';
import '../theme.dart';
import 'widgets.dart';

/// Settings card for the auto-on rule. Fully separate from the dust alert.
class AutoOnCard extends StatelessWidget {
  final DataHub hub;
  const AutoOnCard({super.key, required this.hub});

  Future<void> _toggle(BuildContext context, bool v) async {
    if (v && !hub.autoConsentGiven) {
      final ok = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          icon: Icon(Icons.science_outlined, color: c.z.warn),
          title: const Text('Bench use only'),
          content: const Text(
              'Bench use only. Do not run the ionizer while the pendant is worn until ozone has been measured.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('I understand')),
          ],
        ),
      );
      if (ok != true) return;
      await hub.setAutoConsent();
    }
    await hub.setAutoConfig(hub.autoConfig.copyWith(enabled: v));
  }

  Future<void> _pickTime(BuildContext context, bool start) async {
    final c = hub.autoConfig;
    final m = start ? c.windowStart : c.windowEnd;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t == null) return;
    final v = t.hour * 60 + t.minute;
    await hub.setAutoConfig(start ? c.copyWith(windowStart: v) : c.copyWith(windowEnd: v));
  }

  static String hhmm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = hub.autoConfig;
    void set(AutoOnConfig n) => hub.setAutoConfig(n);

    return ZCard(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      tint: c.enabled ? z.accent : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ZSwitchTile(
          value: c.enabled,
          onChanged: (v) => _toggle(context, v),
          title: 'Auto-on',
          subtitle: 'Turn the ionizer on automatically when the dust index stays above '
              '${c.triggerLevel.round()} for ${c.holdMinutes} min',
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState: c.enabled ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _SliderRow(
                label: 'Trigger level',
                value: c.triggerLevel,
                min: 20,
                max: 250,
                divisions: 46,
                display: '${c.triggerLevel.round()}',
                onChanged: (v) => set(c.copyWith(triggerLevel: v)),
              ),
              _SliderRow(
                label: 'Stays above for',
                value: c.holdMinutes.toDouble(),
                min: 1,
                max: 15,
                divisions: 14,
                display: '${c.holdMinutes} min',
                onChanged: (v) => set(c.copyWith(holdMinutes: v.round())),
              ),
              _SliderRow(
                label: 'Run for',
                value: c.runMinutes.toDouble(),
                min: 1,
                max: 30,
                divisions: 29,
                display: '${c.runMinutes} min',
                onChanged: (v) => set(c.copyWith(runMinutes: v.round())),
              ),
              _SliderRow(
                label: 'Cooldown',
                value: c.cooldownMinutes.toDouble(),
                min: 0,
                max: 120,
                divisions: 24,
                display: '${c.cooldownMinutes} min',
                onChanged: (v) => set(c.copyWith(cooldownMinutes: v.round())),
              ),
              Row(children: [
                Expanded(child: Text('Only between set times', style: TextStyle(color: z.text))),
                Switch(
                  value: c.scheduleEnabled,
                  onChanged: (v) {
                    Haptics.toggle();
                    set(c.copyWith(scheduleEnabled: v));
                  },
                ),
              ]),
              if (c.scheduleEnabled)
                Row(children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.schedule, size: 18),
                    onPressed: () => _pickTime(context, true),
                    label: Text(hhmm(c.windowStart)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('to', style: TextStyle(color: z.muted)),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.schedule, size: 18),
                    onPressed: () => _pickTime(context, false),
                    label: Text(hhmm(c.windowEnd)),
                  ),
                ]),
              const SizedBox(height: 8),
              Text(
                'Uses its own trigger level, separate from the dust alert. Never sends ON while the pendant '
                'reports locked. After a run it waits for the cooldown before it can trigger again.',
                style: TextStyle(color: z.muted, fontSize: ZType.caption),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value, min, max;
  final int divisions;
  final String display;
  final ValueChanged<double> onChanged;
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: z.text))),
          Text(display, style: TextStyle(color: z.accent, fontWeight: FontWeight.w600)),
        ]),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          label: display,
          onChanged: (v) {
            if (v != value) Haptics.toggle();
            onChanged(v);
          },
        ),
      ]),
    );
  }
}

/// The "Auto-on log" list.
class AutoOnLog extends StatelessWidget {
  final DataHub hub;
  const AutoOnLog({super.key, required this.hub});

  static String _time(DateTime t) {
    final now = DateTime.now();
    final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (now.year == t.year && now.month == t.month && now.day == t.day) return hm;
    return '${t.day}/${t.month} $hm';
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final log = hub.autoLog.reversed.take(10).toList();
    return ZCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Auto-on log', style: TextStyle(color: z.text, fontWeight: FontWeight.w600))),
          if (log.isNotEmpty)
            TextButton(
                onPressed: () {
                  Haptics.tap();
                  hub.clearAutoLog();
                },
                child: const Text('Clear')),
        ]),
        if (hub.autoRunning)
          _row(z, Icons.play_circle_outline, z.accent, 'Running now',
              'until ${_time(hub.autoRule.runUntil!)}'),
        if (log.isEmpty && !hub.autoRunning)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('No auto-on events yet.', style: TextStyle(color: z.muted, fontSize: ZType.label)),
          ),
        for (final e in log)
          switch (e.outcome) {
            AutoOutcome.ran => _row(z, Icons.check_circle_outline, z.good, _time(e.time),
                'Dust ${e.triggerValue.round()} · ran ${e.minutes} min'),
            AutoOutcome.stoppedEarly => _row(z, Icons.stop_circle_outlined, z.warn, _time(e.time),
                'Dust ${e.triggerValue.round()} · stopped after ${e.minutes} min'),
            AutoOutcome.skippedLocked => _row(z, Icons.lock_outline, z.bad, _time(e.time),
                'Dust ${e.triggerValue.round()} · skipped: pendant locked'),
          },
      ]),
    );
  }

  Widget _row(ZPalette z, IconData icon, Color color, String time, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          SizedBox(
              width: 76,
              child: Text(time,
                  style: TextStyle(
                      color: z.text, fontSize: ZType.label, fontFeatures: const [FontFeature.tabularFigures()]))),
          Expanded(child: Text(text, style: TextStyle(color: z.muted, fontSize: ZType.label))),
        ]),
      );
}
