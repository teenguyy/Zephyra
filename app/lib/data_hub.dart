import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'automation.dart';
import 'models.dart';
import 'notifier.dart';

/// Holds everything the screens show: latest readings, 24 h history,
/// device status, settings and alerts. Fed by BleService (live) or the
/// built-in demo generator.
class DataHub extends ChangeNotifier {
  DataHub({Notifier? notifier}) : notifier = notifier ?? NoopNotifier();

  /// Phone notifications (set to LocalNotifier in main).
  Notifier notifier;

  /// Sends an ionizer command. Wired to BleService.setIonizer in main, so the
  /// auto-on rule uses exactly the same path as the manual switch.
  Future<bool> Function(bool on, int minutes)? ionizerSender;

  // ---- settings ----
  bool demo = true;
  /// False until the first-launch welcome intro has been finished or skipped.
  bool onboarded = false;
  bool useFahrenheit = false;
  double alertThreshold = 75; // dust index that counts as "high"

  /// How often the pod reads the environment (seconds). Saved on the phone
  /// and sent to the pod, which also keeps it in its own flash.
  static const podIntervalOptions = [15, 30, 60, 120, 300, 600];
  int podIntervalSec = 30;
  bool podReadBusy = false;
  DateTime? lastPodReadingAt;

  /// Wired to BleService in main: send the interval / ask for a reading now.
  Future<bool> Function(int seconds)? podIntervalSender;
  Future<bool> Function()? podReadNowSender;

  /// Listened to by MaterialApp only, so the 2 s readings never rebuild the app root.
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.dark);

  // ---- readings ----
  double? _t, _h, _d;
  int? _mv;
  Reading? latest;
  final List<Reading> _live = [];
  final List<Reading> _demo = [];
  List<Reading> get history => demo ? _demo : _live;
  DateTime? _lastStored;

  // ---- device status ----
  LinkState podLink = LinkState.disconnected;
  LinkState pendantLink = LinkState.disconnected;
  bool scanning = false;
  int? podBattery, pendantBattery;
  IonState ion = IonState.unknown;
  int? ionMinutesLeft;
  String? message;

  // ---- alerts ----
  bool alertActive = false;
  DateTime? _highSince;
  static const alertAfter = Duration(seconds: 60);

  // ---- phone notifications (separate from the in-app banner) ----
  bool notificationsEnabled = false;

  // ---- auto-on (separate from the alert; own settings) ----
  final AutoOnRule autoRule = AutoOnRule();
  AutoOnConfig get autoConfig => autoRule.config;
  bool autoConsentGiven = false;
  bool get autoRunning => autoRule.running;
  List<AutoOnEvent> get autoLog => autoRule.log;
  String? autoMessage;
  Timer? _autoTimer;
  static const _autoLogMax = 30;

  // ---- demo ----
  Timer? _demoTimer;
  final _rng = Random();
  int _spikeTicks = 0;
  DateTime? _demoIonUntil;
  bool demoLockout = false;
  bool demoCharging = false;

  /// Only the demo can report charging for now (the firmware has no charging signal).
  bool get pendantCharging => demo && demoCharging;

  // ---- website + feedback ----
  /// The ZEPHYRA website (Settings → Website opens it in the browser).
  static const websiteUrl = 'https://zephyra-website-beryl.vercel.app/';
  final List<FeedbackEntry> feedback = [];

  static const _keepFor = Duration(hours: 24);
  static const _storeEvery = Duration(seconds: 30);

  void setDemoCharging(bool v) {
    demoCharging = v;
    notifyListeners();
  }

  void setDemoPendantBattery(int v) {
    if (!demo) return;
    pendantBattery = v.clamp(0, 100);
    notifyListeners();
  }

  // ================= battery estimates =================
  // Rough assumptions until real currents are measured with a multimeter:
  // 500 mAh cells; pod ~60 mA for ~3 s per reading and ~1 mA asleep;
  // pendant ~20 mA idle plus ~85 mA while the ionizer runs.
  static const _cellMah = 500.0;

  double? get podHoursLeft {
    final b = podBattery;
    if (b == null) return null;
    final iv = podIntervalSec.toDouble();
    final awake = min(3.0, iv);
    final avg = (awake * 60 + (iv - awake) * 1) / iv;
    return _cellMah * b / 100 / avg;
  }

  double? get pendantHoursLeft {
    final b = pendantBattery;
    if (b == null) return null;
    return _cellMah * b / 100 / (20 + (ion == IonState.on ? 85 : 0));
  }

  static String hoursText(double? h) {
    if (h == null || h.isNaN || h <= 0) return '--';
    if (h >= 48) return '${(h / 24).round()} days';
    if (h >= 10) return '${h.round()} h';
    return '${h.toStringAsFixed(1)} h';
  }

  // ================= feedback =================
  Future<void> addFeedback(FeedbackEntry e) async {
    feedback.add(e);
    notifyListeners();
    (await SharedPreferences.getInstance())
        .setString('feedback', jsonEncode(feedback.map((f) => f.toJson()).toList()));
  }

  // ================= setup / settings =================
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    demo = p.getBool('demo') ?? true;
    onboarded = p.getBool('onboarded') ?? false;
    useFahrenheit = p.getBool('fahrenheit') ?? false;
    alertThreshold = p.getDouble('threshold') ?? 75;
    final iv = p.getInt('podInterval') ?? 30;
    podIntervalSec = podIntervalOptions.contains(iv) ? iv : 30;
    themeMode.value = ThemeMode.values.asNameMap()[p.getString('themeMode')] ?? ThemeMode.dark;
    notificationsEnabled = p.getBool('notifications') ?? false;
    try {
      final f = p.getString('feedback');
      if (f != null) {
        feedback.addAll((jsonDecode(f) as List).cast<Map<String, dynamic>>().map(FeedbackEntry.fromJson));
      }
    } catch (_) {/* ignore corrupt feedback */}
    autoConsentGiven = p.getBool('autoConsent') ?? false;
    try {
      final c = p.getString('autoConfig');
      if (c != null) autoRule.config = AutoOnConfig.fromJson(jsonDecode(c) as Map<String, dynamic>);
      final l = p.getString('autoLog');
      if (l != null) {
        autoRule.log.addAll((jsonDecode(l) as List).cast<Map<String, dynamic>>().map(AutoOnEvent.fromJson));
      }
    } catch (_) {/* ignore corrupt settings */}
    // Re-check the rule even when no readings arrive (so a run always ends).
    _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) => _runAutomation(DateTime.now()));
    final raw = p.getString('history');
    if (raw != null) {
      try {
        final cutoff = DateTime.now().subtract(_keepFor);
        final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        _live.addAll(list.map(Reading.fromJson).where((r) => r.time.isAfter(cutoff)));
      } catch (_) {/* ignore corrupt history */}
    }
    if (demo) _startDemo();
  }

  Future<void> setDemo(bool v) async {
    if (v == demo) return;
    demo = v;
    _t = _h = _d = null;
    _mv = null;
    latest = null;
    lastPodReadingAt = null;
    _lastStored = null;
    alertActive = false;
    _highSince = null;
    v ? _startDemo() : _stopDemo();
    (await SharedPreferences.getInstance()).setBool('demo', v);
    notifyListeners();
  }

  Future<void> setOnboarded(bool v) async {
    onboarded = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('onboarded', v);
  }

  Future<void> setFahrenheit(bool v) async {
    useFahrenheit = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('fahrenheit', v);
  }

  Future<void> setThreshold(double v) async {
    alertThreshold = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setDouble('threshold', v);
  }

  /// Change how often the pod reads (15 s to 10 min).
  Future<void> setPodInterval(int seconds) async {
    if (!podIntervalOptions.contains(seconds) || seconds == podIntervalSec) return;
    podIntervalSec = seconds;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('podInterval', seconds);
    if (demo) {
      _restartDemoTimer();
    } else {
      final send = podIntervalSender;
      if (send != null && !await send(seconds)) {
        setMessage('Saved. It will be sent to the pod when it connects.');
      }
    }
  }

  /// Ask the pod for a fresh reading right now. Returns false if it could not be asked.
  Future<bool> readPodNow() async {
    if (podReadBusy) return true;
    podReadBusy = true;
    notifyListeners();
    try {
      if (demo) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        _demoTick();
        return true;
      }
      final send = podReadNowSender;
      if (send == null || podLink != LinkState.connected) return false;
      final before = lastPodReadingAt;
      if (!await send()) return false;
      // The pod needs ~0.3 s to measure; wait for the new values (max 5 s).
      for (var i = 0; i < 25 && lastPodReadingAt == before; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      return lastPodReadingAt != before;
    } finally {
      podReadBusy = false;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode.value = m;
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('themeMode', m.name);
  }

  /// Returns false if the phone refused notification permission.
  Future<bool> setNotifications(bool v) async {
    if (v && !await notifier.requestPermission()) return false;
    notificationsEnabled = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('notifications', v);
    return true;
  }

  Future<void> setAutoConsent() async {
    autoConsentGiven = true;
    (await SharedPreferences.getInstance()).setBool('autoConsent', true);
  }

  Future<void> setAutoConfig(AutoOnConfig c) async {
    final old = autoRule.config;
    final wasEnabled = old.enabled;
    if (c.triggerLevel != old.triggerLevel || c.holdMinutes != old.holdMinutes) autoRule.resetHold();
    autoRule.config = c;
    if (!c.enabled && wasEnabled && autoRule.running) {
      // Turning auto-on off mid-run switches the ionizer off.
      await _sendIon(false, 1);
      autoRule.evaluate(now: DateTime.now(), dust: _d, ion: IonState.off, pendantConnected: false);
      _saveAutoLog();
    }
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('autoConfig', jsonEncode(c.toJson()));
  }

  Future<void> clearAutoLog() async {
    autoRule.log.clear();
    notifyListeners();
    (await SharedPreferences.getInstance()).remove('autoLog');
  }

  Future<void> clearHistory() async {
    history.clear();
    notifyListeners();
    if (!demo) (await SharedPreferences.getInstance()).remove('history');
  }

  // ================= inputs from BLE / demo =================
  void podValues({double? tempC, double? humidity, double? dust, int? mv, bool fromDemo = false}) {
    if (demo != fromDemo) return; // ignore live data in demo mode and vice versa
    if (tempC != null) _t = tempC;
    if (humidity != null) _h = humidity;
    if (dust != null) _d = dust;
    if (mv != null) _mv = mv;

    final now = DateTime.now();
    if (dust != null) lastPodReadingAt = now;
    latest = Reading(time: now, tempC: _t, humidity: _h, dustIndex: _d, dustMv: _mv);

    if (_lastStored == null || now.difference(_lastStored!) >= _storeEvery) {
      final hist = history;
      hist.add(latest!);
      _lastStored = now;
      final cutoff = now.subtract(_keepFor);
      while (hist.isNotEmpty && hist.first.time.isBefore(cutoff)) {
        hist.removeAt(0);
      }
      if (!demo) _saveHistory();
    }
    _checkAlert(now);
    _runAutomation(now);
    notifyListeners();
  }

  void setLink(bool isPod, LinkState s) {
    if (isPod) {
      podLink = s;
    } else {
      pendantLink = s;
    }
    if (s == LinkState.disconnected) {
      if (isPod) {
        podBattery = null;
        if (!demo) {
          // Don't keep showing old values as if they were live.
          _t = _h = _d = null;
          _mv = null;
          latest = null;
          lastPodReadingAt = null;
          _highSince = null;
          alertActive = false;
        }
      } else {
        pendantBattery = null;
        ion = IonState.unknown;
        ionMinutesLeft = null;
      }
    }
    notifyListeners();
  }

  void setBattery(bool isPod, int percent) {
    if (isPod) {
      podBattery = percent.clamp(0, 100);
    } else {
      pendantBattery = percent.clamp(0, 100);
    }
    notifyListeners();
  }

  void setIon(IonState s, int? minutesLeft) {
    ion = s;
    ionMinutesLeft = minutesLeft;
    notifyListeners();
  }

  void setScanning(bool v) {
    scanning = v;
    notifyListeners();
  }

  void setMessage(String? m) {
    message = m;
    notifyListeners();
  }

  void touch() => notifyListeners();

  void dismissAlert() {
    alertActive = false;
    _highSince = DateTime.now(); // re-alert only if it stays high for another minute
    notifyListeners();
  }

  void dismissAutoMessage() {
    autoMessage = null;
    notifyListeners();
  }

  bool get demoSpikeActive => _spikeTicks > 0;

  /// Demo test tool: ~3 minutes of high dust (90 ticks of 2 s).
  void demoSpike() {
    if (!demo) return;
    _spikeTicks = 90;
    _demoTick();
  }

  /// Demo test tool: the pendant reports state 2 (locked out).
  void setDemoLockout(bool v) {
    demoLockout = v;
    if (demo) {
      _demoIonUntil = null;
      ion = v ? IonState.lockedOut : IonState.off;
      ionMinutesLeft = null;
    }
    notifyListeners();
  }

  /// Demo-mode pull-to-refresh: take a fresh simulated reading now.
  void demoRefresh() {
    if (demo) _demoTick();
  }

  // ================= derived / formatting =================
  DustLevel levelFor(double? d) {
    if (d == null) return DustLevel.unknown;
    if (d < alertThreshold * 0.5) return DustLevel.low;
    if (d < alertThreshold) return DustLevel.moderate;
    return DustLevel.high;
  }

  String get tempUnit => useFahrenheit ? '°F' : '°C';

  /// The single place that converts a °C value to the display unit.
  /// Every temperature on every screen goes through here.
  double? displayTemp(double? c) => c == null ? null : (useFahrenheit ? c * 9 / 5 + 32 : c);

  String temp(double? c) => displayTemp(c)?.toStringAsFixed(1) ?? '--';

  /// +1 rising, -1 falling, 0 steady: last ~2 min of dust vs the 5 min before.
  int get dustTrend {
    final h = history;
    final now = latest?.time;
    if (now == null || h.length < 6) return 0;
    double? avg(Duration from, Duration to) {
      final v = h
          .where((r) => r.dustIndex != null && now.difference(r.time) >= from && now.difference(r.time) < to)
          .map((r) => r.dustIndex!)
          .toList();
      return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    }

    final recent = avg(Duration.zero, const Duration(minutes: 2));
    final before = avg(const Duration(minutes: 2), const Duration(minutes: 7));
    if (recent == null || before == null) return 0;
    final diff = recent - before;
    if (diff.abs() < max(3.0, before * 0.15)) return 0;
    return diff > 0 ? 1 : -1;
  }

  // ================= internals =================
  void _checkAlert(DateTime now) {
    final d = _d;
    if (d != null && d >= alertThreshold) {
      _highSince ??= now;
      if (!alertActive && now.difference(_highSince!) >= alertAfter) {
        alertActive = true;
        if (notificationsEnabled) {
          notifier.show(1, 'Dust is high',
              'The dust index has stayed above ${alertThreshold.round()} for a minute (${d.round()}, uncalibrated).');
        }
      }
    } else {
      _highSince = null;
      alertActive = false;
    }
  }

  bool _autoBusy = false;

  Future<void> _runAutomation(DateTime now) async {
    if (_autoBusy) return;
    _autoBusy = true;
    try {
      final before = autoRule.log.length;
      final action = autoRule.evaluate(
        now: now,
        dust: _d,
        ion: ion,
        pendantConnected: pendantLink == LinkState.connected,
      );
      switch (action) {
        case AutoNone():
          break;
        case AutoTurnOn(:final minutes, :final triggerValue):
          autoMessage = null;
          final ok = await _sendIon(true, minutes);
          if (!ok) {
            autoRule.cancelRun();
            autoMessage = 'Auto-on could not reach the pendant.';
          } else if (notificationsEnabled) {
            notifier.show(2, 'Ionizer switched on automatically',
                'Dust index ${triggerValue.round()} (uncalibrated). Runs for $minutes min.');
          }
        case AutoTurnOff():
          await _sendIon(false, 1);
        case AutoSkippedLocked():
          autoMessage = 'Auto-on skipped: pendant locked';
          if (notificationsEnabled) notifier.show(3, 'Auto-on skipped', 'Pendant locked');
      }
      if (autoRule.log.length != before) {
        while (autoRule.log.length > _autoLogMax) {
          autoRule.log.removeAt(0);
        }
        _saveAutoLog();
      }
      if (action is! AutoNone || autoRule.log.length != before) notifyListeners();
    } finally {
      _autoBusy = false;
    }
  }

  Future<bool> _sendIon(bool on, int minutes) async {
    final send = ionizerSender;
    if (send != null) return send(on, minutes);
    if (demo) {
      demoSetIon(on, minutes);
      return !demoLockout;
    }
    return false;
  }

  Future<void> _saveAutoLog() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('autoLog', jsonEncode(autoRule.log.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveHistory() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('history', jsonEncode(_live.map((r) => r.toJson()).toList()));
  }

  // ---------------- demo generator ----------------
  void _startDemo() {
    _demoTimer?.cancel();
    if (_demo.isEmpty) _seedDemoHistory();
    podLink = LinkState.connected;
    pendantLink = LinkState.connected;
    podBattery = 86;
    pendantBattery = 74;
    ion = demoLockout ? IonState.lockedOut : IonState.off;
    ionMinutesLeft = null;
    // A short pause before the first simulated reading lets the loading
    // skeleton show, the same as waiting for a real pod.
    _demoTimer = Timer(const Duration(milliseconds: 900), () {
      _demoTick();
      _restartDemoTimer();
    });
  }

  /// Demo readings follow the same interval setting as the real pod.
  void _restartDemoTimer() {
    if (!demo) return;
    _demoTimer?.cancel();
    _demoTimer = Timer.periodic(Duration(seconds: podIntervalSec), (_) => _demoTick());
  }

  void _stopDemo() {
    _demoTimer?.cancel();
    _demoTimer = null;
    podLink = LinkState.disconnected;
    pendantLink = LinkState.disconnected;
    podBattery = null;
    pendantBattery = null;
    ion = IonState.unknown;
    ionMinutesLeft = null;
    _demoIonUntil = null;
  }

  double _noise(double a) => (_rng.nextDouble() * 2 - 1) * a;

  Reading _demoAt(DateTime time, {double spike = 0}) {
    final hrs = time.hour + time.minute / 60.0;
    final day = sin((hrs - 9) / 24 * 2 * pi);
    final temp = 27 + 4 * day + _noise(0.2);
    final hum = (62 - 12 * day + _noise(0.8)).clamp(20.0, 95.0);
    final dust = max(5.0, 32 + 14 * sin((hrs - 7) / 24 * 4 * pi) + _noise(3) + spike);
    return Reading(
      time: time,
      tempC: temp,
      humidity: hum.toDouble(),
      dustIndex: dust,
      dustMv: (900 + dust * 5).round(), // ~0.9 V clean air, ~5 mV per unit
    );
  }

  void _seedDemoHistory() {
    final now = DateTime.now();
    const steps = 2880; // 24 h at 30 s
    for (var i = steps; i > 0; i--) {
      final t = now.subtract(Duration(seconds: 30 * i));
      final spike = (i > 360 && i < 420) ? 75.0 : 0.0; // a dusty spell ~3 h ago
      _demo.add(_demoAt(t, spike: spike));
    }
  }

  void _demoTick() {
    double spike = 0;
    if (_spikeTicks > 0) {
      _spikeTicks--;
      spike = 70 + _noise(8);
    } else if (_rng.nextDouble() < 1 / 150) {
      _spikeTicks = 45; // ~90 s of high dust, long enough to trigger an alert
    }
    final until = _demoIonUntil;
    if (until != null) {
      final left = until.difference(DateTime.now());
      if (left.isNegative) {
        _demoIonUntil = null;
        ion = IonState.off;
        ionMinutesLeft = null;
      } else {
        ionMinutesLeft = (left.inSeconds / 60).ceil();
      }
    }
    final r = _demoAt(DateTime.now(), spike: spike);
    podValues(tempC: r.tempC, humidity: r.humidity, dust: r.dustIndex, mv: r.dustMv, fromDemo: true);
  }

  /// Demo-mode stand-in for the pendant's ionizer command.
  void demoSetIon(bool on, int minutes) {
    if (demoLockout) return; // a locked pendant ignores commands
    if (on) {
      _demoIonUntil = DateTime.now().add(Duration(minutes: minutes));
      ion = IonState.on;
      ionMinutesLeft = minutes;
    } else {
      _demoIonUntil = null;
      ion = IonState.off;
      ionMinutesLeft = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _autoTimer?.cancel();
    themeMode.dispose();
    super.dispose();
  }
}

/// One piece of feedback written in the app.
class FeedbackEntry {
  final DateTime time;
  final int rating; // 0 = not rated, 1..5
  final String category;
  final String text;
  final String name;
  const FeedbackEntry(
      {required this.time, required this.rating, required this.category, required this.text, this.name = ''});

  Map<String, dynamic> toJson() =>
      {'t': time.millisecondsSinceEpoch, 'r': rating, 'c': category, 'x': text, 'n': name};

  static FeedbackEntry fromJson(Map<String, dynamic> j) => FeedbackEntry(
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        rating: (j['r'] as num?)?.toInt() ?? 0,
        category: j['c'] as String? ?? 'Other',
        text: j['x'] as String? ?? '',
        name: j['n'] as String? ?? '',
      );
}
