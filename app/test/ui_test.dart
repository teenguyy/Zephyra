import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zephyra_app/app_lock.dart';
import 'package:zephyra_app/automation.dart';
import 'package:zephyra_app/models.dart';
import 'package:zephyra_app/ble_service.dart';
import 'package:zephyra_app/data_hub.dart';
import 'package:zephyra_app/screens/dashboard_screen.dart';
import 'package:zephyra_app/screens/history_screen.dart';
import 'package:zephyra_app/screens/settings_screen.dart';
import 'package:zephyra_app/theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    useGoogleFonts = false; // no network in tests
  });

  group('Fahrenheit', () {
    test('displayTemp / temp convert every value when °F is on', () async {
      final hub = DataHub();
      expect(hub.temp(25), '25.0');
      expect(hub.tempUnit, '°C');
      await hub.setFahrenheit(true);
      expect(hub.displayTemp(25), closeTo(77, 1e-9));
      expect(hub.displayTemp(-40), closeTo(-40, 1e-9));
      expect(hub.temp(0), '32.0');
      expect(hub.tempUnit, '°F');
      expect(hub.displayTemp(null), isNull);
    });
  });

  test('history decimation keeps the range and caps the point count', () {
    final t0 = DateTime(2026);
    final pts = [for (var i = 0; i < 2880; i++) (t0.add(Duration(seconds: 30 * i)), i.toDouble())];
    final d = decimate(pts, 240);
    expect(d.length, 240);
    expect(d.first.$2, lessThan(20));
    expect(d.last.$2, greaterThan(2860));
  });

  test('palettes lerp for the animated theme switch', () {
    final mid = ZPalette.dark.lerp(ZPalette.light, 0.5);
    expect(mid.bg, isNot(ZPalette.dark.bg));
    expect(mid.bg, isNot(ZPalette.light.bg));
    expect(ZPalette.dark.lerp(ZPalette.light, 1).bg, ZPalette.light.bg);
  });

  for (final b in Brightness.values) {
    testWidgets('dashboard renders in ${b.name} mode, skeleton then values in °F', (tester) async {
      final hub = DataHub();
      await hub.setFahrenheit(true);
      await tester.pumpWidget(MaterialApp(
        theme: zephyraTheme(b),
        home: Scaffold(body: DashboardScreen(hub: hub, ble: BleService(hub))),
      ));
      expect(find.text('Temperature'), findsNothing); // skeleton while waiting
      hub.podValues(tempC: 25, humidity: 50, dust: 40, mv: 1100, fromDemo: true);
      await tester.pumpAndSettle();
      expect(find.text('Temperature'), findsOneWidget);
      expect(find.text('77.0'), findsOneWidget); // 25 °C shown as °F
      expect(find.text(' °F'), findsWidgets);
      expect(find.text('uncalibrated'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final b in Brightness.values) {
    testWidgets('settings renders in ${b.name} mode and auto-on asks for consent once', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final hub = DataHub();
      final lock = AppLock(store: MemorySecretStore(), useBiometricPlugin: false);
      await tester.pumpWidget(MaterialApp(
        theme: zephyraTheme(b),
        home: Scaffold(body: SettingsScreen(hub: hub, lock: lock)),
      ));
      expect(find.text('Auto-on'), findsOneWidget);
      expect(find.text('Lock with PIN'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);

      await tester.tap(find.text('Auto-on'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bench use only. Do not run the ionizer while the pendant is worn'), findsOneWidget);
      await tester.tap(find.text('I understand'));
      await tester.pumpAndSettle();
      expect(hub.autoConfig.enabled, isTrue);
      expect(find.text('Trigger level'), findsOneWidget);

      // Second time: no dialog.
      await tester.tap(find.text('Auto-on'));
      await tester.pumpAndSettle();
      expect(hub.autoConfig.enabled, isFalse);
      await tester.tap(find.text('Auto-on'));
      await tester.pumpAndSettle();
      expect(find.text('I understand'), findsNothing);
      expect(hub.autoConfig.enabled, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  test('auto-on rule against live hub ion state: turns on, then skips when locked', () async {
    final hub = DataHub();
    hub.setLink(false, LinkState.connected);
    hub.setIon(IonState.off, null);
    await hub.setAutoConfig(const AutoOnConfig(enabled: true, triggerLevel: 80, holdMinutes: 1, runMinutes: 2));
    final sent = <bool>[];
    hub.ionizerSender = (on, m) async {
      sent.add(on);
      hub.setIon(on ? IonState.on : IonState.off, on ? m : null);
      return true;
    };
    final t0 = DateTime(2026, 11, 13, 12);
    final r = hub.autoRule;
    expect(r.evaluate(now: t0, dust: 120, ion: hub.ion, pendantConnected: true), isA<AutoNone>());
    final a = r.evaluate(now: t0.add(const Duration(minutes: 1)), dust: 120, ion: hub.ion, pendantConnected: true);
    expect(a, isA<AutoTurnOn>());
    expect(hub.autoRunning, isTrue);

    hub.setIon(IonState.lockedOut, null);
    r.cancelRun();
    final b = r.evaluate(now: t0.add(const Duration(minutes: 2)), dust: 120, ion: hub.ion, pendantConnected: true);
    final c = r.evaluate(now: t0.add(const Duration(minutes: 3)), dust: 120, ion: hub.ion, pendantConnected: true);
    expect([b, c].whereType<AutoSkippedLocked>(), hasLength(1));
    expect([b, c].whereType<AutoTurnOn>(), isEmpty);
  });
}
