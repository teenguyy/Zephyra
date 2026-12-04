import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_lock.dart';
import '../data_hub.dart';
import '../theme.dart';
import 'auto_on_card.dart';
import 'feedback_sheet.dart';
import 'lock_screen.dart';
import 'pod_reading_card.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  final DataHub hub;
  final AppLock lock;
  const SettingsScreen({super.key, required this.hub, required this.lock});

  Future<void> _openPin(BuildContext context, PinMode mode) => Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (c) => LockScreen(lock: lock, mode: mode, onDone: () => Navigator.of(c).pop()),
      ));

  Future<void> _setLock(BuildContext context, bool v) async {
    if (v) {
      await _openPin(context, PinMode.setup);
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Turn off the app lock?'),
          content: const Text('Your PIN will be deleted from this phone.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Turn off')),
          ],
        ),
      );
      if (ok == true) await lock.disable();
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ListenableBuilder(
      listenable: Listenable.merge([hub, lock]),
      builder: (context, _) {
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: ZSpace.page,
          children: [
            const PageTitle('Settings'),
            const SectionTitle('Pod readings'),
            PodIntervalCard(hub: hub),
            const SectionTitle('Dust alert'),
            ZCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Alert when the dust index stays above ${hub.alertThreshold.round()} for 1 minute',
                    style: TextStyle(color: z.text)),
                Slider(
                  value: hub.alertThreshold,
                  min: 20,
                  max: 200,
                  divisions: 36,
                  label: hub.alertThreshold.round().toString(),
                  onChanged: (v) {
                    if (v != hub.alertThreshold) Haptics.toggle();
                    hub.setThreshold(v);
                  },
                ),
                Text(
                  'Low = below half the threshold, Moderate = up to the threshold, High = above it. '
                  'Record a clean-air reading with your pod, then set the threshold well above it.',
                  style: TextStyle(color: z.muted, fontSize: ZType.caption),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ZSwitchTile(
                value: hub.notificationsEnabled,
                onChanged: (v) async {
                  final ok = await hub.setNotifications(v);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Notifications are blocked. Allow them in the phone settings.')));
                  }
                },
                title: 'Notifications',
                subtitle: 'Also show a phone notification when the alert fires',
              ),
            ),
            const SectionTitle('Pendant auto-on'),
            AutoOnCard(hub: hub),
            const SizedBox(height: 12),
            AutoOnLog(hub: hub),
            const SectionTitle('App lock'),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(children: [
                ZSwitchTile(
                  value: lock.enabled,
                  onChanged: (v) => _setLock(context, v),
                  title: 'Lock with PIN',
                  subtitle: 'Ask for a 4–6 digit PIN when the app opens',
                ),
                if (lock.enabled) ...[
                  ListTile(
                    leading: Icon(Icons.pin_outlined, color: z.accent),
                    title: const Text('Change PIN'),
                    trailing: Icon(Icons.chevron_right, color: z.muted),
                    onTap: () {
                      Haptics.tap();
                      _openPin(context, PinMode.change);
                    },
                  ),
                  ZSwitchTile(
                    value: lock.biometricsEnabled,
                    onChanged: lock.biometricsAvailable ? lock.setBiometrics : null,
                    title: 'Fingerprint / face unlock',
                    subtitle: lock.biometricsAvailable
                        ? 'The PIN still works as a fallback'
                        : 'No fingerprint or face is set up on this phone',
                  ),
                ],
              ]),
            ),
            const SectionTitle('Appearance'),
            ZCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Theme', style: TextStyle(color: z.text)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto)),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                    ],
                    selected: {hub.themeMode.value},
                    onSelectionChanged: (s) {
                      Haptics.toggle();
                      hub.setThemeMode(s.first);
                    },
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ZSwitchTile(
                value: hub.useFahrenheit,
                onChanged: hub.setFahrenheit,
                title: 'Show °F',
                subtitle: 'Applies to every temperature, feels like, dew point and the history chart',
              ),
            ),
            const SectionTitle('Website'),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.public, color: z.info),
                title: Text('Visit ZEPHYRA website', style: TextStyle(color: z.text)),
                subtitle: Text('Download updates, app guide and feedback · zephyra-website-beryl.vercel.app',
                    style: TextStyle(color: z.muted)),
                trailing: Icon(Icons.open_in_new, color: z.muted),
                onTap: () async {
                  Haptics.tap();
                  final messenger = ScaffoldMessenger.of(context);
                  var ok = false;
                  try {
                    ok = await launchUrl(Uri.parse(DataHub.websiteUrl), mode: LaunchMode.externalApplication);
                  } catch (_) {
                    ok = false;
                  }
                  if (!ok) {
                    messenger.showSnackBar(const SnackBar(
                        content: Text('Could not open the browser. Visit ${DataHub.websiteUrl}')));
                  }
                },
              ),
            ),
            const SectionTitle('Feedback'),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.feedback_outlined, color: z.accent),
                title: Text('Send feedback', style: TextStyle(color: z.text)),
                subtitle: Text('Rate the app, report a bug or suggest an idea', style: TextStyle(color: z.muted)),
                trailing: Icon(Icons.chevron_right, color: z.muted),
                onTap: () {
                  Haptics.tap();
                  showFeedbackSheet(context, hub);
                },
              ),
            ),
            if (hub.feedback.isNotEmpty) ...[
              const SizedBox(height: 12),
              ZCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Your feedback', style: TextStyle(color: z.text, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final f in hub.feedback.reversed.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(children: [
                        Text('${feedbackTime(f.time)} · ${f.category}${f.rating > 0 ? ' · ${'★' * f.rating}' : ''}',
                            style: TextStyle(color: z.muted, fontSize: ZType.label)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(f.text.isEmpty ? '—' : f.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(color: z.muted, fontSize: ZType.label)),
                        ),
                      ]),
                    ),
                ]),
              ),
            ],
            const SectionTitle('Data'),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.delete_outline, color: z.bad),
                title: Text('Clear history', style: TextStyle(color: z.text)),
                subtitle: Text(hub.demo ? 'Clears the demo history' : 'Clears the saved 24 h history',
                    style: TextStyle(color: z.muted)),
                onTap: () async {
                  Haptics.tap();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Clear history?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
                      ],
                    ),
                  );
                  if (ok == true) await hub.clearHistory();
                },
              ),
            ),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.play_circle_outline, color: z.accent),
                title: Text('Show welcome intro', style: TextStyle(color: z.text)),
                subtitle: Text('Replay the animated introduction', style: TextStyle(color: z.muted)),
                onTap: () {
                  Haptics.tap();
                  hub.setOnboarded(false);
                },
              ),
            ),
            const SectionTitle('About'),
            ZCard(
              child: Text(
                'ZEPHYRA prototype app v0.6.0.\n\n'
                'Sensor pod: ESP32-C3 Super Mini, GP2Y1014AU0F dust sensor and DHT11 temperature/humidity sensor.\n\n'
                'The dust index comes from the GP2Y1014AU0F optical sensor and is indicative only. '
                'It is not a certified PM2.5 or AQI measurement unless the sensor has been calibrated '
                'against a reference instrument.\n\n'
                'This app makes no medical or health-protection claims.',
                style: TextStyle(color: z.muted, fontSize: ZType.label, height: 1.4),
              ),
            ),
          ],
        );
      },
    );
  }
}
