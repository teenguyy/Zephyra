import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import 'ble_uuids.dart';
import 'data_hub.dart';
import 'models.dart';

/// Finds the ZEPHYRA devices, connects to each one separately and feeds
/// their readings into the DataHub. The phone is the only central; the pod
/// and pendant are two independent peripherals.
///
/// Reliability rules (v0.6):
///  * waits for the real Bluetooth state (it is "unknown" for a moment at start),
///  * stops scanning before connecting,
///  * runs one Bluetooth operation at a time (Android fails overlapping ones),
///  * retries writes, and reconnects the pendant if the link drops unexpectedly.
class BleService {
  final DataHub hub;
  BleService(this.hub);

  final Map<String, ScanResult> found = {};
  BluetoothDevice? pod, pendant;
  BluetoothCharacteristic? _ionCommand;
  BluetoothCharacteristic? _ionStateChar;
  BluetoothCharacteristic? _podConfig;
  final Map<bool, List<StreamSubscription>> _subs = {true: [], false: []};
  StreamSubscription<List<ScanResult>>? _scanSub;
  final List<BluetoothCharacteristic> _readable = [];
  final Set<bool> _connecting = {};
  final Set<bool> _userDisconnect = {};
  DateTime? _ionOnSentAt;

  /// Last error in plain words, for snack bars.
  String? lastError;

  // ---------- one Bluetooth operation at a time ----------
  Future<void> _lock = Future.value();
  Future<T> _op<T>(Future<T> Function() f) {
    final prev = _lock;
    final done = Completer<void>();
    _lock = done.future;
    return prev.then((_) => f()).whenComplete(done.complete);
  }

  static String nameOf(ScanResult r) {
    final adv = r.advertisementData.advName;
    if (adv.isNotEmpty) return adv;
    if (r.device.platformName.isNotEmpty) return r.device.platformName;
    // Name sometimes arrives late (scan response); fall back to the service.
    final uuids = r.advertisementData.serviceUuids.map((u) => u.toString().toLowerCase());
    if (uuids.any((u) => ZUuids.matches(u, ZUuids.ionService))) return ZUuids.pendantName;
    if (uuids.any((u) => ZUuids.matches(u, ZUuids.dustService))) return ZUuids.podName;
    return '';
  }

  /// Turns raw plugin errors into something a person can act on.
  static String friendly(Object e) {
    final s = e.toString();
    if (s.contains('Timed out') || s.contains('timeout')) {
      return 'The device did not answer. Keep it close, check it is switched on, and try again.';
    }
    if (s.contains('canceled') || s.contains('cancelled') || s.contains('fbp-code: 10')) {
      return 'The connection was interrupted. Try again.';
    }
    if (s.contains('133')) return 'Bluetooth glitch on the phone. Try again in a few seconds.';
    if (s.contains('writeCharacteristic') || s.contains('UNKNOWN_BLE_ERROR') || s.contains('busy')) {
      return 'Bluetooth was busy. Try again in a second.';
    }
    if (s.contains('not connected') || s.contains('disconnected')) return 'The device is not connected.';
    return 'Bluetooth error. Try again.';
  }

  Future<bool> _ensurePermissions() async {
    if (!Platform.isAndroid) return true; // iOS asks automatically (Info.plist text)
    final res = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse, // only used by Android 11 and older
    ].request();
    final scan = res[Permission.bluetoothScan]?.isGranted ?? false;
    final conn = res[Permission.bluetoothConnect]?.isGranted ?? false;
    return scan && conn;
  }

  /// The adapter reports "unknown" for a short time after the app starts,
  /// even when Bluetooth is on. Wait for the real answer.
  Future<BluetoothAdapterState> _adapterState({Duration wait = const Duration(seconds: 3)}) async {
    final now = FlutterBluePlus.adapterStateNow;
    if (now == BluetoothAdapterState.on || now == BluetoothAdapterState.off) return now;
    try {
      return await FlutterBluePlus.adapterState
          .where((s) => s == BluetoothAdapterState.on || s == BluetoothAdapterState.off)
          .first
          .timeout(wait);
    } catch (_) {
      return FlutterBluePlus.adapterStateNow;
    }
  }

  Future<void> scan() async {
    if (hub.demo) {
      hub.setMessage('Turn off demo mode to scan for real devices.');
      return;
    }
    if (hub.scanning) return;
    if (!await _ensurePermissions()) {
      hub.setMessage('Bluetooth permission was denied. Allow it in phone settings.');
      return;
    }
    var state = await _adapterState();
    if (state != BluetoothAdapterState.on && Platform.isAndroid) {
      try {
        await FlutterBluePlus.turnOn();
      } catch (_) {}
      state = await _adapterState(wait: const Duration(seconds: 8));
      if (state != BluetoothAdapterState.on) {
        // turnOn() returns before the radio is fully up on some phones.
        try {
          state = await FlutterBluePlus.adapterState
              .where((s) => s == BluetoothAdapterState.on)
              .first
              .timeout(const Duration(seconds: 6));
        } catch (_) {}
      }
    }
    if (state != BluetoothAdapterState.on) {
      hub.setMessage('Please switch Bluetooth on.');
      return;
    }

    found.clear();
    hub.setMessage(null);
    hub.setScanning(true);
    await _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        if (nameOf(r).startsWith('ZEPHYRA')) found[r.device.remoteId.str] = r;
      }
      hub.touch();
    });
    try {
      if (FlutterBluePlus.isScanningNow) await FlutterBluePlus.stopScan();
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
      await FlutterBluePlus.isScanning.where((s) => s == false).first;
    } catch (e) {
      hub.setMessage('Scan failed. ${friendly(e)}');
    }
    hub.setScanning(false);
    if (found.isEmpty) hub.setMessage('No ZEPHYRA devices found. Are they switched on and nearby?');
  }

  Future<void> connect(ScanResult r) => _connect(r.device, nameOf(r).contains('POD'));

  Future<void> _connect(BluetoothDevice d, bool isPod, {bool quiet = false}) async {
    if (_connecting.contains(isPod)) return;
    _connecting.add(isPod);
    _userDisconnect.remove(isPod);
    hub.setLink(isPod, LinkState.connecting);
    try {
      // Android often fails a connect started while a scan is running.
      try {
        if (FlutterBluePlus.isScanningNow) await FlutterBluePlus.stopScan();
      } catch (_) {}
      hub.setScanning(false);

      Object? lastErr;
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          await d.connect(timeout: const Duration(seconds: 15), autoConnect: false);
          lastErr = null;
          break;
        } catch (e) {
          lastErr = e;
          try {
            await d.disconnect();
          } catch (_) {}
          await Future.delayed(Duration(milliseconds: 700 * (attempt + 1)));
        }
      }
      if (lastErr != null) throw lastErr;

      for (final s in _subs[isPod]!) {
        await s.cancel();
      }
      _subs[isPod]!.clear();
      _subs[isPod]!.add(d.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) _onDropped(d, isPod);
      }));

      // Let Android finish MTU / connection setup before discovery.
      await Future.delayed(const Duration(milliseconds: 400));
      final services = await _op(() => d.discoverServices());
      for (final s in services) {
        for (final c in s.characteristics) {
          final u = c.uuid.toString();
          if (ZUuids.matches(u, ZUuids.temperature)) {
            await _listen(isPod, c, (v) {
              final t = _s16(v, 0);
              if (t != null) hub.podValues(tempC: t / 100.0);
            });
          } else if (ZUuids.matches(u, ZUuids.humidity)) {
            await _listen(isPod, c, (v) {
              final h = _u16(v, 0);
              if (h != null) hub.podValues(humidity: h / 100.0);
            });
          } else if (ZUuids.matches(u, ZUuids.dustChar)) {
            await _listen(isPod, c, (v) {
              final mv = _u16(v, 0);
              final idx = _u16(v, 2);
              hub.podValues(mv: mv, dust: idx?.toDouble());
            });
          } else if (ZUuids.matches(u, ZUuids.batteryLevel)) {
            await _listen(isPod, c, (v) {
              if (v.isNotEmpty) hub.setBattery(isPod, v[0]);
            });
          } else if (ZUuids.matches(u, ZUuids.ionState)) {
            _ionStateChar = c;
            await _listen(isPod, c, (v) {
              if (v.isEmpty) return;
              final st = switch (v[0]) {
                0 => IonState.off,
                1 => IonState.on,
                2 => IonState.lockedOut,
                _ => IonState.unknown,
              };
              hub.setIon(st, v.length > 1 && v[1] > 0 ? v[1] : null);
              // Byte 3 (firmware 0.6+): 1 = the pendant restarted because the battery voltage dipped.
              if (v.length > 2 && v[2] == 1) {
                hub.setMessage('The pendant restarted after a power dip. '
                    'Check the diode to the ESP32 5V pin (use a 1N5819) and the battery charge.');
              }
            });
          } else if (ZUuids.matches(u, ZUuids.ionCommand)) {
            _ionCommand = c;
          } else if (ZUuids.matches(u, ZUuids.podConfig)) {
            _podConfig = c;
          }
        }
      }
      if (isPod) {
        pod = d;
      } else {
        pendant = d;
      }
      hub.setMessage(null);
      hub.setLink(isPod, LinkState.connected);
      if (isPod) await setPodInterval(hub.podIntervalSec); // the phone's setting wins
    } catch (e) {
      // Drop the listeners first so this cleanup does not trigger a reconnect loop.
      for (final s in _subs[isPod]!) {
        await s.cancel();
      }
      _subs[isPod]!.clear();
      try {
        await d.disconnect();
      } catch (_) {}
      hub.setLink(isPod, LinkState.disconnected);
      if (!quiet) hub.setMessage('Could not connect. ${friendly(e)}');
    } finally {
      _connecting.remove(isPod);
    }
  }

  /// The link dropped. If the person did not ask for it, try to get it back.
  void _onDropped(BluetoothDevice d, bool isPod) {
    if (_connecting.contains(isPod)) return; // a connect attempt handles its own failures
    hub.setLink(isPod, LinkState.disconnected);
    if (isPod) {
      _podConfig = null;
    } else {
      _ionCommand = null;
      _ionStateChar = null;
      final sent = _ionOnSentAt;
      if (sent != null && DateTime.now().difference(sent) < const Duration(seconds: 6)) {
        hub.setMessage('The pendant dropped off right after the ionizer switched on. '
            'That is usually a power dip resetting the ESP32: use a 1N5819 (not 1N4007) to the 5V pin '
            'and charge the battery.');
      }
    }
    _readable.removeWhere((c) => c.remoteId == d.remoteId);
    if (_userDisconnect.contains(isPod) || hub.demo) return;
    unawaited(_reconnect(d, isPod));
  }

  Future<void> _reconnect(BluetoothDevice d, bool isPod) async {
    for (var i = 0; i < 4; i++) {
      await Future.delayed(Duration(seconds: 2 + i * 2));
      if (_userDisconnect.contains(isPod) || hub.demo) return;
      final link = isPod ? hub.podLink : hub.pendantLink;
      if (link == LinkState.connected || link == LinkState.connecting) return;
      if (await _adapterState() != BluetoothAdapterState.on) return;
      await _connect(d, isPod, quiet: true);
      if ((isPod ? hub.podLink : hub.pendantLink) == LinkState.connected) return;
    }
  }

  Future<void> disconnect(bool isPod) async {
    _userDisconnect.add(isPod);
    final d = isPod ? pod : pendant;
    try {
      await d?.disconnect();
    } catch (_) {}
    hub.setLink(isPod, LinkState.disconnected);
  }

  bool _linkUp(BluetoothCharacteristic c) {
    final d = c.remoteId == pod?.remoteId ? pod : (c.remoteId == pendant?.remoteId ? pendant : null);
    return d?.isConnected ?? false;
  }

  /// Write with response, one operation at a time, retried up to 3 times.
  Future<void> _write(BluetoothCharacteristic c, List<int> bytes) async {
    Object? last;
    for (var i = 0; i < 3; i++) {
      try {
        await _op(() => c.write(bytes, withoutResponse: false, timeout: 6));
        return;
      } catch (e) {
        last = e;
        if (!_linkUp(c)) break;
        await Future.delayed(Duration(milliseconds: 300 * (i + 1)));
      }
    }
    throw last ?? Exception('write failed');
  }

  /// Ask the pendant to switch the ionizer. The firmware decides; it may refuse
  /// (locked out) and always switches off by itself after [minutes].
  /// Returns true once the pendant reports the new state.
  Future<bool> setIonizer(bool on, int minutes) async {
    lastError = null;
    if (hub.demo) {
      hub.demoSetIon(on, minutes);
      return true;
    }
    final c = _ionCommand;
    if (c == null || hub.pendantLink != LinkState.connected) {
      lastError = 'The pendant is not connected. Connect it on the Devices tab.';
      return false;
    }
    try {
      if (on) _ionOnSentAt = DateTime.now();
      await _write(c, [on ? 1 : 0, minutes.clamp(1, 30)]);
    } catch (e) {
      lastError = hub.pendantLink == LinkState.connected
          ? friendly(e)
          : 'The pendant disconnected. If this happens when switching ON, it is a power dip (see Devices).';
      hub.setMessage('Pendant: $lastError');
      return false;
    }
    // Confirm: wait for the state notification, then fall back to a read.
    final want = on ? IonState.on : IonState.off;
    for (var i = 0; i < 15; i++) {
      if (hub.ion == want) return true;
      if (hub.ion == IonState.lockedOut && on) {
        lastError = 'The pendant is locked and refused to switch on.';
        return false;
      }
      if (hub.pendantLink != LinkState.connected) {
        lastError = 'The pendant disconnected right after the command (likely a power dip).';
        return false;
      }
      await Future.delayed(const Duration(milliseconds: 200));
    }
    final sc = _ionStateChar;
    if (sc != null) {
      try {
        await _op(() => sc.read(timeout: 5));
        await Future.delayed(const Duration(milliseconds: 200));
      } catch (_) {}
    }
    if (hub.ion == want) return true;
    lastError = 'The pendant got the command but did not confirm it. Try again.';
    return false;
  }

  /// Tell the pod how often to read the environment (15-600 s).
  Future<bool> setPodInterval(int seconds) async {
    final c = _podConfig;
    if (c == null) return false;
    final int s = seconds < 15 ? 15 : (seconds > 600 ? 600 : seconds);
    try {
      await _write(c, [0x02, s & 0xFF, s >> 8]);
      return true;
    } catch (e) {
      hub.setMessage('Could not send the interval to the pod. ${friendly(e)}');
      return false;
    }
  }

  /// Ask the pod to measure right now; the values arrive by notification.
  Future<bool> readPodNow() async {
    final c = _podConfig;
    if (c == null) return false;
    try {
      await _write(c, [0x03]);
      return true;
    } catch (e) {
      hub.setMessage('Could not reach the pod. ${friendly(e)}');
      return false;
    }
  }

  /// Pull-to-refresh: re-read every readable characteristic. Values still
  /// arrive through onValueReceived, so nothing else changes.
  Future<void> refresh() async {
    if (pod == null && pendant == null) {
      hub.setMessage('No device connected. Scan on the Devices tab.');
      return;
    }
    for (final c in List.of(_readable)) {
      if (!_linkUp(c)) {
        _readable.remove(c);
        continue;
      }
      try {
        await _op(() => c.read(timeout: 5));
      } catch (_) {
        _readable.remove(c); // stale after a disconnect
      }
    }
  }

  Future<void> _listen(bool isPod, BluetoothCharacteristic c, void Function(List<int>) onData) async {
    _subs[isPod]!.add(c.onValueReceived.listen(onData));
    if (c.properties.notify) {
      try {
        await _op(() => c.setNotifyValue(true, timeout: 6));
      } catch (_) {
        // Retry once; a busy stack right after connect is common on Android.
        await Future.delayed(const Duration(milliseconds: 300));
        await _op(() => c.setNotifyValue(true, timeout: 6));
      }
    }
    if (c.properties.read) {
      _readable.removeWhere((x) => x.remoteId == c.remoteId && x.uuid == c.uuid);
      _readable.add(c);
      try {
        await _op(() => c.read(timeout: 5)); // the value arrives through onValueReceived
      } catch (_) {}
    }
  }

  static int? _u16(List<int> v, int o) => v.length >= o + 2 ? v[o] | (v[o + 1] << 8) : null;

  static int? _s16(List<int> v, int o) {
    final u = _u16(v, o);
    if (u == null) return null;
    return u >= 0x8000 ? u - 0x10000 : u;
  }
}
