import 'models.dart';

/// Settings for the auto-on rule. Separate from the dust alert threshold.
class AutoOnConfig {
  final bool enabled;
  final double triggerLevel; // dust index
  final int holdMinutes; // X: how long it must stay above the trigger
  final int runMinutes; // N: 1..30
  final int cooldownMinutes; // M
  final bool scheduleEnabled;
  final int windowStart; // minutes after midnight, e.g. 8*60
  final int windowEnd; // minutes after midnight, e.g. 20*60

  const AutoOnConfig({
    this.enabled = false,
    this.triggerLevel = 90,
    this.holdMinutes = 1,
    this.runMinutes = 5,
    this.cooldownMinutes = 15,
    this.scheduleEnabled = false,
    this.windowStart = 8 * 60,
    this.windowEnd = 20 * 60,
  });

  AutoOnConfig copyWith({
    bool? enabled,
    double? triggerLevel,
    int? holdMinutes,
    int? runMinutes,
    int? cooldownMinutes,
    bool? scheduleEnabled,
    int? windowStart,
    int? windowEnd,
  }) =>
      AutoOnConfig(
        enabled: enabled ?? this.enabled,
        triggerLevel: triggerLevel ?? this.triggerLevel,
        holdMinutes: holdMinutes ?? this.holdMinutes,
        runMinutes: (runMinutes ?? this.runMinutes).clamp(1, 30),
        cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
        scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
        windowStart: windowStart ?? this.windowStart,
        windowEnd: windowEnd ?? this.windowEnd,
      );

  /// True if [t] falls inside the schedule window (or there is no window).
  /// Handles windows that cross midnight, e.g. 22:00–06:00.
  bool inWindow(DateTime t) {
    if (!scheduleEnabled) return true;
    final m = t.hour * 60 + t.minute;
    if (windowStart == windowEnd) return true; // whole day
    if (windowStart < windowEnd) return m >= windowStart && m < windowEnd;
    return m >= windowStart || m < windowEnd;
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'trigger': triggerLevel,
        'hold': holdMinutes,
        'run': runMinutes,
        'cool': cooldownMinutes,
        'sched': scheduleEnabled,
        'ws': windowStart,
        'we': windowEnd,
      };

  static AutoOnConfig fromJson(Map<String, dynamic> j) => const AutoOnConfig().copyWith(
        enabled: j['enabled'] as bool?,
        triggerLevel: (j['trigger'] as num?)?.toDouble(),
        holdMinutes: j['hold'] as int?,
        runMinutes: j['run'] as int?,
        cooldownMinutes: j['cool'] as int?,
        scheduleEnabled: j['sched'] as bool?,
        windowStart: j['ws'] as int?,
        windowEnd: j['we'] as int?,
      );
}

enum AutoOutcome { ran, stoppedEarly, skippedLocked }

/// One line of the "Auto-on log".
class AutoOnEvent {
  final DateTime time;
  final double triggerValue;
  final int minutes; // planned run length, or actual minutes when stopped early
  final AutoOutcome outcome;
  const AutoOnEvent({required this.time, required this.triggerValue, required this.minutes, required this.outcome});

  Map<String, dynamic> toJson() =>
      {'t': time.millisecondsSinceEpoch, 'v': triggerValue, 'm': minutes, 'o': outcome.name};

  static AutoOnEvent fromJson(Map<String, dynamic> j) => AutoOnEvent(
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        triggerValue: (j['v'] as num).toDouble(),
        minutes: j['m'] as int,
        outcome: AutoOutcome.values.asNameMap()[j['o']] ?? AutoOutcome.ran,
      );
}

sealed class AutoAction {
  const AutoAction();
}

class AutoNone extends AutoAction {
  const AutoNone();
}

/// Send ON for [minutes].
class AutoTurnOn extends AutoAction {
  final int minutes;
  final double triggerValue;
  const AutoTurnOn(this.minutes, this.triggerValue);
}

/// Send OFF: the run time is over.
class AutoTurnOff extends AutoAction {
  const AutoTurnOff();
}

/// The rule fired but the pendant reports state 2. Nothing is sent.
class AutoSkippedLocked extends AutoAction {
  final double triggerValue;
  const AutoSkippedLocked(this.triggerValue);
}

/// The auto-on rule. Pure logic: no timers, no Bluetooth, no Flutter.
/// Call [evaluate] on every new reading (and periodically); act on the
/// returned [AutoAction]. Completed runs and skips are appended to [log].
class AutoOnRule {
  AutoOnConfig config;
  AutoOnRule([this.config = const AutoOnConfig()]);

  /// Ionizer state can lag the command by a few seconds over Bluetooth;
  /// during this grace period an "off" report does not end the run.
  static const stateGrace = Duration(seconds: 10);

  DateTime? _highSince;
  DateTime? _runStart;
  DateTime? _runUntil;
  double _runTrigger = 0;
  DateTime? _cooldownUntil;
  final List<AutoOnEvent> log = [];

  bool get running => _runStart != null;
  DateTime? get runUntil => _runUntil;
  DateTime? get cooldownUntil => _cooldownUntil;
  bool inCooldown(DateTime now) => _cooldownUntil != null && now.isBefore(_cooldownUntil!);

  /// Forget the pending hold timer (e.g. after settings change).
  void resetHold() => _highSince = null;

  AutoAction evaluate({
    required DateTime now,
    required double? dust,
    required IonState ion,
    required bool pendantConnected,
  }) {
    // ---- a run is in progress ----
    if (_runStart != null) {
      if (!pendantConnected) {
        _endRun(now, early: true);
        return const AutoNone();
      }
      if (!now.isBefore(_runUntil!)) {
        _endRun(now, early: false);
        return const AutoTurnOff();
      }
      // Stopped by the user, by the firmware, or by a lockout.
      final settled = now.difference(_runStart!) >= stateGrace;
      if (settled && ion != IonState.on) {
        _endRun(now, early: true);
      }
      return const AutoNone();
    }

    // ---- idle: should we start? ----
    if (!config.enabled || !pendantConnected || dust == null) {
      _highSince = null;
      return const AutoNone();
    }
    if (dust < config.triggerLevel) {
      _highSince = null;
      return const AutoNone();
    }
    _highSince ??= now;
    if (now.difference(_highSince!) < Duration(minutes: config.holdMinutes)) return const AutoNone();
    if (inCooldown(now)) return const AutoNone();
    if (!config.inWindow(now)) return const AutoNone();
    if (ion == IonState.on) {
      // Already on (switched on by hand). Leave it alone and wait again.
      _highSince = null;
      return const AutoNone();
    }

    _highSince = null;
    if (ion == IonState.lockedOut) {
      // Never send ON to a locked pendant. Back off for one cooldown so the
      // log isn't flooded while the pendant stays locked.
      _cooldownUntil = now.add(Duration(minutes: config.cooldownMinutes));
      log.add(AutoOnEvent(time: now, triggerValue: dust, minutes: 0, outcome: AutoOutcome.skippedLocked));
      return AutoSkippedLocked(dust);
    }

    _runStart = now;
    _runUntil = now.add(Duration(minutes: config.runMinutes));
    _runTrigger = dust;
    return AutoTurnOn(config.runMinutes, dust);
  }

  /// The ON command could not be sent: forget the run, no cooldown.
  void cancelRun() {
    _runStart = null;
    _runUntil = null;
  }

  void _endRun(DateTime now, {required bool early}) {
    final start = _runStart!;
    final mins = early ? (now.difference(start).inSeconds / 60).ceil() : config.runMinutes;
    log.add(AutoOnEvent(
      time: start,
      triggerValue: _runTrigger,
      minutes: mins,
      outcome: early ? AutoOutcome.stoppedEarly : AutoOutcome.ran,
    ));
    _runStart = null;
    _runUntil = null;
    _cooldownUntil = now.add(Duration(minutes: config.cooldownMinutes));
  }
}
