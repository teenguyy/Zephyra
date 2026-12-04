import 'package:material_ui/material_ui.dart';

import 'app_lock.dart';
import 'ble_service.dart';
import 'data_hub.dart';
import 'notifier.dart';
import 'screens/dashboard_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/history_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/widgets.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hub = DataHub(notifier: LocalNotifier());
  final lock = AppLock();
  await Future.wait([hub.load(), lock.load()]);
  final ble = BleService(hub);
  // Auto-on sends through the same path as the manual switch.
  hub.ionizerSender = ble.setIonizer;
  hub.podIntervalSender = ble.setPodInterval;
  hub.podReadNowSender = ble.readPodNow;
  runApp(ZephyraApp(hub: hub, ble: ble, lock: lock));
}

class ZephyraApp extends StatelessWidget {
  final DataHub hub;
  final BleService ble;
  final AppLock lock;
  const ZephyraApp({super.key, required this.hub, required this.ble, required this.lock});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: hub.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'ZEPHYRA',
        debugShowCheckedModeBanner: false,
        theme: zephyraTheme(Brightness.light),
        darkTheme: zephyraTheme(Brightness.dark),
        themeMode: mode,
        // MaterialApp lerps the two ThemeData objects (including ZPalette)
        // so the light/dark switch cross-fades every colour.
        themeAnimationDuration: const Duration(milliseconds: 450),
        themeAnimationCurve: Curves.easeInOut,
        home: ListenableBuilder(
          listenable: hub,
          builder: (context, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: hub.onboarded
                ? LockGate(key: const ValueKey('app'), lock: lock, child: HomeShell(hub: hub, ble: ble, lock: lock))
                : OnboardingScreen(key: const ValueKey('intro'), onDone: () => hub.setOnboarded(true)),
          ),
        ),
      ),
    );
  }
}

/// Shows the lock screen above the app (so the app keeps its state) at
/// launch, on first run (PIN setup) and after 30 s in the background.
class LockGate extends StatefulWidget {
  final AppLock lock;
  final Widget child;
  const LockGate({super.key, required this.lock, required this.child});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      widget.lock.onBackground(DateTime.now());
    } else if (state == AppLifecycleState.resumed) {
      widget.lock.onForeground(DateTime.now());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.lock,
      builder: (context, _) {
        final lock = widget.lock;
        final Widget? overlay = lock.needsSetup
            ? LockScreen(key: const ValueKey('setup'), lock: lock, mode: PinMode.setup)
            : lock.needsUnlock
                ? LockScreen(key: const ValueKey('unlock'), lock: lock)
                : null;
        return Stack(children: [
          // Not built into the tree's focus/semantics while locked.
          Offstage(offstage: overlay != null, child: TickerMode(enabled: overlay == null, child: widget.child)),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: overlay ?? const SizedBox.shrink(key: ValueKey('none')),
          ),
        ]);
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  final DataHub hub;
  final BleService ble;
  final AppLock lock;
  const HomeShell({super.key, required this.hub, required this.ble, required this.lock});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final List<Widget> _pages = [
    DashboardScreen(hub: widget.hub, ble: widget.ble, onOpenDevices: () => setState(() => _index = 2)),
    HistoryScreen(hub: widget.hub),
    DevicesScreen(hub: widget.hub, ble: widget.ble),
    SettingsScreen(hub: widget.hub, lock: widget.lock),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // IndexedStack keeps each tab's state; _TabEntrance fades + lifts the
        // newly selected tab in, which reads as a smooth page transition.
        child: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _pages.length; i++) _TabEntrance(active: i == _index, child: _pages[i]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          if (i == _index) return;
          Haptics.toggle();
          setState(() => _index = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.air), label: 'Air'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'History'),
          NavigationDestination(icon: Icon(Icons.bluetooth), label: 'Devices'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}

class _TabEntrance extends StatefulWidget {
  final bool active;
  final Widget child;
  const _TabEntrance({required this.active, required this.child});

  @override
  State<_TabEntrance> createState() => _TabEntranceState();
}

class _TabEntranceState extends State<_TabEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: widget.active ? 1 : 0);
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(covariant _TabEntrance old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: widget.active,
      child: FadeTransition(
        opacity: _curve,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(_curve),
          child: widget.child,
        ),
      ),
    );
  }
}
