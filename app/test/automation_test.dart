import 'package:flutter_test/flutter_test.dart';
import 'package:zephyra_app/automation.dart';
import 'package:zephyra_app/models.dart';

void main() {
  const cfg = AutoOnConfig(
    enabled: true,
    triggerLevel: 90,
    holdMinutes: 2,
    runMinutes: 5,
    cooldownMinutes: 10,
  );
  final t0 = DateTime(2026, 11, 13, 12, 0);

  AutoAction step(AutoOnRule r, Duration at, double? dust, {IonState ion = IonState.off, bool connected = true}) =>
      r.evaluate(now: t0.add(at), dust: dust, ion: ion, pendantConnected: connected);

  /// Feed high dust every 30 s from [from] until [until] (inclusive) and
  /// return the first non-None action.
  AutoAction feedHigh(AutoOnRule r, Duration from, Duration until, {IonState ion = IonState.off}) {
    for (var t = from; t <= until; t += const Duration(seconds: 30)) {
      final a = step(r, t, 120, ion: ion);
      if (a is! AutoNone) return a;
    }
    return const AutoNone();
  }

  group('trigger', () {
    test('fires only after dust stays above the trigger for X minutes', () {
      final r = AutoOnRule(cfg);
      expect(step(r, Duration.zero, 120), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 1), 120), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 1, seconds: 59), 120), isA<AutoNone>());
      final a = step(r, const Duration(minutes: 2), 120);
      expect(a, isA<AutoTurnOn>());
      expect((a as AutoTurnOn).minutes, 5);
      expect(a.triggerValue, 120);
      expect(r.running, isTrue);
    });

    test('a dip below the trigger restarts the hold timer', () {
      final r = AutoOnRule(cfg);
      step(r, Duration.zero, 120);
      step(r, const Duration(minutes: 1, seconds: 30), 50); // dip
      expect(step(r, const Duration(minutes: 2), 120), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 3, seconds: 59), 120), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 4), 120), isA<AutoTurnOn>());
    });

    test('uses its own trigger level, not the alert threshold', () {
      final r = AutoOnRule(cfg.copyWith(triggerLevel: 150));
      expect(feedHigh(r, Duration.zero, const Duration(minutes: 10)), isA<AutoNone>()); // 120 < 150
    });

    test('does nothing when disabled or the pendant is not connected', () {
      final off = AutoOnRule(cfg.copyWith(enabled: false));
      expect(feedHigh(off, Duration.zero, const Duration(minutes: 10)), isA<AutoNone>());

      final r = AutoOnRule(cfg);
      for (var m = 0; m <= 10; m++) {
        expect(step(r, Duration(minutes: m), 120, connected: false), isA<AutoNone>());
      }
    });

    test('switches off after N minutes and logs the run', () {
      final r = AutoOnRule(cfg);
      expect(feedHigh(r, Duration.zero, const Duration(minutes: 2)), isA<AutoTurnOn>());
      expect(step(r, const Duration(minutes: 6), 120, ion: IonState.on), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 7), 120, ion: IonState.on), isA<AutoTurnOff>());
      expect(r.running, isFalse);
      expect(r.log.single.outcome, AutoOutcome.ran);
      expect(r.log.single.minutes, 5);
      expect(r.log.single.triggerValue, 120);
      expect(r.log.single.time, t0.add(const Duration(minutes: 2)));
    });

    test('run length is clamped to 1..30 minutes', () {
      expect(cfg.copyWith(runMinutes: 0).runMinutes, 1);
      expect(cfg.copyWith(runMinutes: 99).runMinutes, 30);
    });

    test('a manual switch-off ends the run early', () {
      final r = AutoOnRule(cfg);
      feedHigh(r, Duration.zero, const Duration(minutes: 2));
      step(r, const Duration(minutes: 2, seconds: 5), 120, ion: IonState.off); // within grace: ignored
      expect(r.running, isTrue);
      step(r, const Duration(minutes: 3), 120, ion: IonState.off);
      expect(r.running, isFalse);
      expect(r.log.single.outcome, AutoOutcome.stoppedEarly);
    });
  });

  group('cooldown', () {
    test('cannot trigger again until M minutes after the run ended', () {
      final r = AutoOnRule(cfg);
      feedHigh(r, Duration.zero, const Duration(minutes: 2)); // on at 2
      expect(step(r, const Duration(minutes: 7), 120, ion: IonState.on), isA<AutoTurnOff>()); // off at 7
      // cooldown until 17; dust stays high the whole time
      expect(feedHigh(r, const Duration(minutes: 7, seconds: 30), const Duration(minutes: 16, seconds: 59)),
          isA<AutoNone>());
      expect(r.inCooldown(t0.add(const Duration(minutes: 16, seconds: 59))), isTrue);
      expect(step(r, const Duration(minutes: 17), 120), isA<AutoTurnOn>());
    });

    test('hold timer still needs X minutes after the cooldown if dust was low', () {
      final r = AutoOnRule(cfg);
      feedHigh(r, Duration.zero, const Duration(minutes: 2));
      step(r, const Duration(minutes: 7), 120, ion: IonState.on); // off, cooldown to 17
      step(r, const Duration(minutes: 17), 40); // low
      expect(step(r, const Duration(minutes: 18), 120), isA<AutoNone>());
      expect(step(r, const Duration(minutes: 20), 120), isA<AutoTurnOn>());
    });
  });

  group('schedule window', () {
    final sched = cfg.copyWith(scheduleEnabled: true, windowStart: 8 * 60, windowEnd: 20 * 60);

    test('inWindow handles normal and overnight windows', () {
      expect(sched.inWindow(DateTime(2026, 1, 1, 7, 59)), isFalse);
      expect(sched.inWindow(DateTime(2026, 1, 1, 8, 0)), isTrue);
      expect(sched.inWindow(DateTime(2026, 1, 1, 19, 59)), isTrue);
      expect(sched.inWindow(DateTime(2026, 1, 1, 20, 0)), isFalse);

      final night = cfg.copyWith(scheduleEnabled: true, windowStart: 22 * 60, windowEnd: 6 * 60);
      expect(night.inWindow(DateTime(2026, 1, 1, 23, 0)), isTrue);
      expect(night.inWindow(DateTime(2026, 1, 1, 5, 59)), isTrue);
      expect(night.inWindow(DateTime(2026, 1, 1, 12, 0)), isFalse);

      expect(cfg.inWindow(DateTime(2026, 1, 1, 3, 0)), isTrue); // schedule off
    });

    test('does not fire outside the window, fires once inside it', () {
      final r = AutoOnRule(sched);
      DateTime at(int h, int m) => DateTime(2026, 11, 13, h, m);
      AutoAction ev(int h, int m) => r.evaluate(now: at(h, m), dust: 120, ion: IonState.off, pendantConnected: true);
      for (var m = 40; m < 60; m++) {
        expect(ev(7, m), isA<AutoNone>(), reason: '07:$m is before 08:00');
      }
      expect(ev(8, 0), isA<AutoTurnOn>());
    });
  });

  group('lockout', () {
    test('never sends ON when the pendant reports state 2', () {
      final r = AutoOnRule(cfg);
      final actions = <AutoAction>[];
      for (var t = Duration.zero; t <= const Duration(minutes: 60); t += const Duration(seconds: 30)) {
        actions.add(step(r, t, 150, ion: IonState.lockedOut));
      }
      expect(actions.whereType<AutoTurnOn>(), isEmpty);
      expect(actions.whereType<AutoSkippedLocked>(), isNotEmpty);
      expect(r.running, isFalse);
    });

    test('a skip is logged and backs off for one cooldown', () {
      final r = AutoOnRule(cfg);
      final a = feedHigh(r, Duration.zero, const Duration(minutes: 2), ion: IonState.lockedOut);
      expect(a, isA<AutoSkippedLocked>());
      expect(r.log.single.outcome, AutoOutcome.skippedLocked);
      expect(
          feedHigh(r, const Duration(minutes: 2, seconds: 30), const Duration(minutes: 11, seconds: 30),
              ion: IonState.lockedOut),
          isA<AutoNone>());
      expect(r.log, hasLength(1));
    });

    test('a lockout during a run ends the run', () {
      final r = AutoOnRule(cfg);
      feedHigh(r, Duration.zero, const Duration(minutes: 2));
      step(r, const Duration(minutes: 3), 120, ion: IonState.lockedOut);
      expect(r.running, isFalse);
      expect(r.log.single.outcome, AutoOutcome.stoppedEarly);
    });
  });

  test('config and events survive a JSON round trip', () {
    final c = AutoOnConfig.fromJson(cfg.copyWith(scheduleEnabled: true, windowStart: 60).toJson());
    expect(c.enabled, isTrue);
    expect(c.triggerLevel, 90);
    expect(c.holdMinutes, 2);
    expect(c.scheduleEnabled, isTrue);
    expect(c.windowStart, 60);

    final e = AutoOnEvent(time: t0, triggerValue: 101.5, minutes: 5, outcome: AutoOutcome.skippedLocked);
    final back = AutoOnEvent.fromJson(e.toJson());
    expect(back.time, t0);
    expect(back.triggerValue, 101.5);
    expect(back.outcome, AutoOutcome.skippedLocked);
  });
}
