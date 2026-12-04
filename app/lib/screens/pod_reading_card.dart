import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data_hub.dart';
import '../models.dart';
import '../theme.dart';
import 'widgets.dart';

String intervalLabel(int s) => s < 60 ? '$s s' : '${s ~/ 60} min';

String _ago(DateTime? t) {
  if (t == null) return 'no reading yet';
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 5) return 'just now';
  if (d.inSeconds < 60) return '${d.inSeconds} s ago';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  return '${d.inHours} h ago';
}

Future<void> _readNow(BuildContext context, DataHub hub) async {
  Haptics.tap();
  final ok = await hub.readPodNow();
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(hub.podLink == LinkState.connected
          ? 'The pod did not answer. Its firmware may need the update with "read now".'
          : 'Pod not connected. Connect it on the Devices tab.'),
    ));
  }
}

/// The "Read now" button. Used on the dashboard and in Settings.
class ReadNowButton extends StatelessWidget {
  final DataHub hub;
  const ReadNowButton({super.key, required this.hub});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return FilledButton.tonalIcon(
      onPressed: hub.podReadBusy ? null : () => _readNow(context, hub),
      icon: hub.podReadBusy
          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: z.accent))
          : const Icon(Icons.sensors),
      label: Text(hub.podReadBusy ? 'Reading…' : 'Read now'),
    );
  }
}

/// Dashboard card: when the last reading came in, how often the pod reads, and "Read now".
class PodReadingCard extends StatefulWidget {
  final DataHub hub;
  final VoidCallback? onConnect;
  const PodReadingCard({super.key, required this.hub, this.onConnect});

  @override
  State<PodReadingCard> createState() => _PodReadingCardState();
}

class _PodReadingCardState extends State<PodReadingCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Refresh the "x s ago" text once a second.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final hub = widget.hub;
    if (!hub.demo && hub.podLink != LinkState.connected) {
      return ZCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(children: [
          Icon(Icons.bluetooth_disabled, color: z.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ZEPHYRA not connected', style: TextStyle(color: z.text)),
              Text('No readings until the pod connects',
                  style: TextStyle(color: z.muted, fontSize: ZType.caption)),
            ]),
          ),
          if (widget.onConnect != null)
            FilledButton.tonal(
              onPressed: () {
                Haptics.tap();
                widget.onConnect!();
              },
              child: const Text('Connect'),
            ),
        ]),
      );
    }
    return ZCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(children: [
        Icon(Icons.schedule, color: z.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Last reading: ${_ago(hub.lastPodReadingAt)}', style: TextStyle(color: z.text)),
            Text('Pod reads every ${intervalLabel(hub.podIntervalSec)}',
                style: TextStyle(color: z.muted, fontSize: ZType.caption)),
          ]),
        ),
        ReadNowButton(hub: hub),
      ]),
    );
  }
}

/// Settings card: choose the reading interval (15 s – 10 min).
class PodIntervalCard extends StatelessWidget {
  final DataHub hub;
  const PodIntervalCard({super.key, required this.hub});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    const opts = DataHub.podIntervalOptions;
    final found = opts.indexOf(hub.podIntervalSec);
    final int i = found < 0 ? 1 : found; // 1 = 30 s default
    return ZCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Read the environment every', style: TextStyle(color: z.text))),
          Pill(intervalLabel(opts[i]), color: z.accent),
        ]),
        Slider(
          value: i.toDouble(),
          min: 0,
          max: (opts.length - 1).toDouble(),
          divisions: opts.length - 1,
          label: intervalLabel(opts[i]),
          onChanged: (v) {
            final s = opts[v.round()];
            if (s != hub.podIntervalSec) {
              Haptics.toggle();
              hub.setPodInterval(s);
            }
          },
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final s in [opts.first, opts.last])
            Text(intervalLabel(s), style: TextStyle(color: z.muted, fontSize: ZType.caption)),
        ]),
        const SizedBox(height: 8),
        Text(
          'Shorter = quicker alerts and auto-on, but the pod battery runs down faster. '
          'Longer = longer battery life, but alerts and auto-on can react up to one interval later.',
          style: TextStyle(color: z.muted, fontSize: ZType.caption),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text('Need a reading right now?', style: TextStyle(color: z.text)),
          ),
          ReadNowButton(hub: hub),
        ]),
      ]),
    );
  }
}
