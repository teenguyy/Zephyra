import 'package:material_ui/material_ui.dart';

import '../ble_service.dart';
import '../data_hub.dart';
import '../models.dart';
import '../pendant_art.dart';
import '../theme.dart';
import 'widgets.dart';

class DevicesScreen extends StatelessWidget {
  final DataHub hub;
  final BleService ble;
  const DevicesScreen({super.key, required this.hub, required this.ble});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) {
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: ZSpace.page,
          children: [
            const PageTitle('Devices'),
            const SizedBox(height: 16),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ZSwitchTile(
                value: hub.demo,
                onChanged: hub.setDemo,
                title: 'Demo mode',
                subtitle: 'Simulated readings, for use before the hardware is ready',
              ),
            ),
            if (hub.demo) ...[
              const SectionTitle('Demo test tools'),
              ZCard(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(children: [
                  ListTile(
                    leading: Icon(Icons.cloud, color: z.warn),
                    title: const Text('Simulate a dust spike'),
                    subtitle: Text(
                        hub.demoSpikeActive ? 'Spike running…' : 'High dust for 3 minutes, to test alerts and auto-on',
                        style: TextStyle(color: z.muted, fontSize: ZType.label)),
                    trailing: OutlinedButton(
                      onPressed: hub.demoSpikeActive
                          ? null
                          : () {
                              Haptics.tap();
                              hub.demoSpike();
                            },
                      child: const Text('Start'),
                    ),
                  ),
                  ZSwitchTile(
                    value: hub.demoLockout,
                    onChanged: hub.setDemoLockout,
                    title: 'Simulate pendant lockout',
                    subtitle: 'Pendant reports state 2 (locked, wearable mode)',
                  ),
                  ZSwitchTile(
                    value: hub.demoCharging,
                    onChanged: hub.setDemoCharging,
                    title: 'Simulate pendant charging',
                    subtitle: 'Shows the pendant as charging',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Pendant battery (demo): ${hub.pendantBattery ?? 0}%', style: TextStyle(color: z.text)),
                      Slider(
                        value: (hub.pendantBattery ?? 74).clamp(5, 100).toDouble(),
                        min: 5,
                        max: 100,
                        divisions: 19,
                        onChanged: (v) => hub.setDemoPendantBattery(v.round()),
                      ),
                    ]),
                  ),
                ]),
              ),
            ],
            const SectionTitle('Connected'),
            _DeviceRow(
              name: 'Sensor pod',
              icon: Icons.sensors,
              state: hub.podLink,
              battery: hub.podBattery,
              onDisconnect: hub.demo ? null : () => ble.disconnect(true),
            ),
            const SizedBox(height: 12),
            _DeviceRow(
              name: 'Pendant',
              icon: Icons.blur_on,
              state: hub.pendantLink,
              battery: hub.pendantBattery,
              onDisconnect: hub.demo ? null : () => ble.disconnect(false),
            ),
            const SectionTitle('Hardware'),
            ZCard(
              child: Column(children: [
                Row(children: [
                  PendantPreview(ionOn: hub.ion == IonState.on, width: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Pendant', style: TextStyle(color: z.text, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      hub.pendantLink == LinkState.connected
                          ? BatteryStatus(
                              percent: hub.pendantBattery,
                              timeLeft: DataHub.hoursText(hub.pendantHoursLeft),
                              extra: hub.pendantCharging
                                  ? ' · charging'
                                  : (hub.ion == IonState.on ? ' · ionizer on' : ''),
                            )
                          : Text('Not connected', style: TextStyle(color: z.muted, fontSize: ZType.label)),
                    ]),
                  ),
                ]),
                Divider(height: 28, color: z.line),
                Row(children: [
                  const SizedBox(width: 4),
                  const PodPreview(width: 48),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Sensor pod', style: TextStyle(color: z.text, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      hub.podLink == LinkState.connected
                          ? BatteryStatus(percent: hub.podBattery, timeLeft: DataHub.hoursText(hub.podHoursLeft))
                          : Text('Not connected', style: TextStyle(color: z.muted, fontSize: ZType.label)),
                    ]),
                  ),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text('Time left is a rough estimate.', style: TextStyle(color: z.muted, fontSize: ZType.caption)),
            ),
            const SectionTitle('Find devices'),
            FilledButton.icon(
              onPressed: (hub.demo || hub.scanning)
                  ? null
                  : () {
                      Haptics.tap();
                      ble.scan();
                    },
              icon: hub.scanning
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.bluetooth_searching),
              label: Text(hub.scanning ? 'Scanning…' : 'Scan for ZEPHYRA devices'),
            ),
            if (hub.message != null) ...[
              const SizedBox(height: 10),
              Text(hub.message!, style: TextStyle(color: z.warn, fontSize: ZType.label)),
            ],
            const SizedBox(height: 12),
            for (final r in ble.found.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZCard(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: ListTile(
                    leading:
                        Icon(BleService.nameOf(r).contains('POD') ? Icons.sensors : Icons.blur_on, color: z.accent),
                    title: Text(BleService.nameOf(r), style: TextStyle(color: z.text)),
                    subtitle: Text('Signal ${r.rssi} dBm', style: TextStyle(color: z.muted)),
                    trailing: OutlinedButton(
                        onPressed: () {
                          Haptics.tap();
                          ble.connect(r);
                        },
                        child: const Text('Connect')),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DeviceRow extends StatelessWidget {
  final String name;
  final IconData icon;
  final LinkState state;
  final int? battery;
  final VoidCallback? onDisconnect;
  const _DeviceRow({required this.name, required this.icon, required this.state, this.battery, this.onDisconnect});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final (label, color) = switch (state) {
      LinkState.connected => ('Connected', z.good),
      LinkState.connecting => ('Connecting…', z.warn),
      LinkState.scanning => ('Scanning…', z.warn),
      LinkState.disconnected => ('Not connected', z.muted),
    };
    return ZCard(
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: fade(color, 0.14), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(color: z.text, fontWeight: FontWeight.w600)),
            Text(label, style: TextStyle(color: color, fontSize: ZType.label)),
          ]),
        ),
        if (state == LinkState.connected && onDisconnect != null)
          TextButton(
              onPressed: () {
                Haptics.tap();
                onDisconnect!();
              },
              child: const Text('Disconnect')),
      ]),
    );
  }
}
