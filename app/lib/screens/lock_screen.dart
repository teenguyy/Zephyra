import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_lock.dart';
import '../theme.dart';
import 'widgets.dart';

enum PinMode { unlock, setup, change }

/// Full-screen PIN pad used for unlocking, first-run setup and changing the PIN.
class LockScreen extends StatefulWidget {
  final AppLock lock;
  final PinMode mode;

  /// Called when setup / change finishes (unlock just flips lock.unlocked).
  final VoidCallback? onDone;
  const LockScreen({super.key, required this.lock, this.mode = PinMode.unlock, this.onDone});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

enum _Step { verifyOld, enterNew, confirmNew, unlock }

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  String? _first;
  String? _error;
  bool _busy = false;
  late _Step _step = switch (widget.mode) {
    PinMode.unlock => _Step.unlock,
    PinMode.setup => _Step.enterNew,
    PinMode.change => _Step.verifyOld,
  };
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  Timer? _tick;

  bool get _entering => _step == _Step.enterNew || _step == _Step.confirmNew;

  @override
  void initState() {
    super.initState();
    if (widget.mode == PinMode.unlock && widget.lock.biometricsEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.lock.blockedFor(DateTime.now()) != null && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _shake.dispose();
    _tick?.cancel();
    super.dispose();
  }

  String get _title => switch (_step) {
        _Step.unlock => 'Enter your PIN',
        _Step.verifyOld => 'Enter your current PIN',
        _Step.enterNew => widget.mode == PinMode.setup ? 'Set a PIN to lock ZEPHYRA' : 'Enter a new PIN',
        _Step.confirmNew => 'Confirm the PIN',
      };

  Future<void> _bio() async {
    Haptics.tap();
    await widget.lock.unlockWithBiometrics();
  }

  void _fail(String msg) {
    HapticFeedback.heavyImpact();
    _shake.forward(from: 0);
    setState(() {
      _error = msg;
      _pin = '';
    });
  }

  Future<void> _digit(String d) async {
    if (_busy || _pin.length >= 6) return;
    if (widget.lock.blockedFor(DateTime.now()) != null) return;
    Haptics.toggle();
    setState(() {
      _pin += d;
      _error = null;
    });
    // The PIN length isn't stored, so 4–5 digit PINs are submitted with the
    // button; a 6th digit submits straight away.
    if (_pin.length == 6) await _submit();
  }

  void _back() {
    if (_pin.isEmpty) return;
    Haptics.toggle();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_pin.length < 4) {
      _fail('Use 4 to 6 digits');
      return;
    }
    setState(() => _busy = true);
    try {
      switch (_step) {
        case _Step.unlock:
          if (!await widget.lock.unlockWithPin(_pin)) _failWrong();
        case _Step.verifyOld:
          if (await widget.lock.checkPin(_pin)) {
            setState(() {
              _step = _Step.enterNew;
              _pin = '';
            });
          } else {
            _failWrong();
          }
        case _Step.enterNew:
          setState(() {
            _first = _pin;
            _pin = '';
            _step = _Step.confirmNew;
          });
        case _Step.confirmNew:
          if (_pin == _first) {
            await widget.lock.setPin(_pin);
            Haptics.tap();
            widget.onDone?.call();
          } else {
            _first = null;
            _step = _Step.enterNew;
            _fail('PINs did not match. Try again.');
          }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _failWrong() {
    final b = widget.lock.blockedFor(DateTime.now());
    _fail(b != null ? 'Too many tries. Wait ${b.inSeconds + 1} s.' : 'Wrong PIN');
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final blocked = widget.lock.blockedFor(DateTime.now());
    final showBio = widget.mode == PinMode.unlock && widget.lock.biometricsEnabled && widget.lock.biometricsAvailable;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(children: [
                if (widget.mode != PinMode.unlock)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: Icon(Icons.close, color: z.muted),
                      onPressed: () {
                        if (widget.mode == PinMode.setup) widget.lock.skipSetup();
                        widget.onDone?.call();
                      },
                    ),
                  ),
                const Spacer(),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: fade(z.accent, 0.14)),
                  child: Icon(Icons.lock_outline, color: z.accent, size: 30),
                ),
                const SizedBox(height: 18),
                Text(_title,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: z.text, fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  _entering ? '4 to 6 digits. Stored only as a secure hash on this phone.' : 'ZEPHYRA is locked',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: z.muted, fontSize: ZType.label),
                ),
                const SizedBox(height: 26),
                AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) {
                    final t = _shake.value;
                    final dx = t == 0 ? 0.0 : 10 * (1 - t) * (((t * 8).floor().isEven) ? 1 : -1);
                    return Transform.translate(offset: Offset(dx, 0), child: child);
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 6; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          margin: const EdgeInsets.symmetric(horizontal: 7),
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? z.accent : Colors.transparent,
                            border: Border.all(color: i < _pin.length ? z.accent : (i < 4 ? z.muted : z.line), width: 1.6),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 20,
                  child: Text(
                    blocked != null ? 'Too many tries. Wait ${blocked.inSeconds + 1} s.' : (_error ?? ''),
                    style: TextStyle(color: z.bad, fontSize: ZType.label),
                  ),
                ),
                const Spacer(),
                _Pad(
                  onDigit: _digit,
                  onBack: _back,
                  onOk: _pin.length >= 4 && !_busy ? _submit : null,
                  okLabel: _step == _Step.unlock ? 'Unlock' : 'Continue',
                  leading: showBio
                      ? IconButton(
                          iconSize: 30,
                          onPressed: _bio,
                          icon: Icon(Icons.fingerprint, color: z.accent),
                          tooltip: 'Use fingerprint or face',
                        )
                      : null,
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBack;
  final VoidCallback? onOk;
  final Widget? leading;
  final String okLabel;
  const _Pad({required this.onDigit, required this.onBack, required this.onOk, required this.okLabel, this.leading});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    Widget key(String d) => _Key(label: d, onTap: () => onDigit(d));
    return Column(children: [
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
      ])
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [for (final d in row) key(d)]),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        SizedBox(width: 80, height: 80, child: Center(child: leading)),
        key('0'),
        SizedBox(
          width: 80,
          height: 80,
          child: Center(
            child: IconButton(
                onPressed: onBack, tooltip: 'Delete', icon: Icon(Icons.backspace_outlined, color: z.muted)),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: onOk, child: Text(okLabel)),
      ),
    ]);
  }
}

class _Key extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Key({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: z.card,
        shape: CircleBorder(side: BorderSide(color: z.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Center(
              child: Text(label, style: TextStyle(color: z.text, fontSize: 26, fontWeight: FontWeight.w500)),
            ),
          ),
        ),
      ),
    );
  }
}
