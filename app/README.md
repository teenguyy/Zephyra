# ZEPHYRA app (Flutter, Android + iPhone) — v0.4.1

Hardware: ESP32-C3 Super Mini boards, GP2Y1014AU0F dust sensor and DHT11 temperature/humidity sensor in the pod.

Shows live **dust index, temperature, humidity, feels-like temperature, dew point, comfort level,
battery levels** and **pendant status**, with a 24 h history chart and dust alerts.
**Demo mode** (on by default) simulates readings so you can use the app before the hardware exists.

## 1. Install the tools (once)
1. Install Flutter: https://docs.flutter.dev/get-started/install
2. Install Android Studio (for Android). For iPhone you need a Mac with Xcode.
3. Run `flutter doctor` and fix anything it marks with ✗.

## 2. Project setup
The `android/` and `ios/` folders are now included and already contain the Bluetooth,
biometric and notification setup (see "Native setup" below). `platform_setup/` is kept for reference only.

## 3. Run it
```
cd zephyra_app
flutter pub get
flutter run
```
Connect a phone with USB debugging on (Android) or run on an iPhone from Xcode.
Bluetooth does not work in the Android emulator, but demo mode does.

If `flutter pub get` complains about versions, run `flutter pub upgrade --major-versions`
— **except** keep `flutter_blue_plus` on 1.x (2.x changed how `connect()` works).

## 4. Screens
| Tab | What it shows |
|---|---|
| Air | Dust gauge (Low / Moderate / High), temperature, humidity, feels like, dew point, comfort, pod battery, pendant card with the ionizer switch |
| History | 1 h / 6 h / 24 h chart for dust, temperature or humidity, with min / average / max |
| Devices | Demo-mode switch (+ demo test tools: dust spike, pendant lockout), Bluetooth scan, connect / disconnect pod and pendant |
| Settings | Dust alert threshold + phone notifications, pendant auto-on rule + log, app lock (PIN / biometrics), theme (System / Light / Dark), °C / °F, clear history, disclaimer |

## 5. What the ESP32 firmware must send (Bluetooth contract)
| Device name | Service | Characteristic | Data |
|---|---|---|---|
| ZEPHYRA-POD | 0x181A | 0x2A6E temperature | int16, 0.01 °C, little-endian, notify |
| ZEPHYRA-POD | 0x181A | 0x2A6F humidity | uint16, 0.01 %, notify |
| ZEPHYRA-POD | b7e10000-… | b7e10001-… dust | uint16 sensor mV + uint16 dust index, notify |
| both | 0x180F | 0x2A19 battery | uint8 %, read/notify |
| ZEPHYRA-PND | b7e10010-… | b7e10011-… ionizer state | uint8 (0 off, 1 on, 2 locked) + uint8 minutes left, notify |
| ZEPHYRA-PND | b7e10010-… | b7e10012-… ionizer command | write uint8 on/off + uint8 minutes |
| ZEPHYRA-PND | b7e10010-… | b7e10013-… pendant light | write uint8 type (0 single, 1 RGB) + r, g, b + brightness % + flags (bit0 breathe, bit1 low-battery blink, bit2 charging pulse, bit3 alert flash) |

Full UUIDs are in `lib/ble_uuids.dart`.

## Native setup (v0.2)
Android:
- `android/app/src/main/kotlin/com/zephyra/zephyra_app/MainActivity.kt` — `FlutterFragmentActivity` (local_auth).
- `android/app/src/main/AndroidManifest.xml` — Bluetooth permissions, `USE_BIOMETRIC`, `POST_NOTIFICATIONS`, `VIBRATE`; label "ZEPHYRA".
- `android/app/build.gradle.kts` — core library desugaring + `desugar_jdk_libs` (flutter_local_notifications), `androidx.appcompat`.
- `android/app/src/main/res/values{,-night}/styles.xml` — `LaunchTheme` parent `Theme.AppCompat.DayNight.NoActionBar` (local_auth).

iOS:
- `ios/Runner/Info.plist` — Bluetooth keys, `NSFaceIDUsageDescription`; display name "ZEPHYRA".
- `ios/Runner/AppDelegate.swift` — notification-centre delegate so alerts show while the app is open.

## Notes
- The dust index is indicative and uncalibrated, and the app labels it that way. It is not PM2.5 or AQI.
- Alerts show as an in-app banner. With Settings → Notifications on, they also show as a phone
  notification (while the app is running; there is no background service).
- Auto-on (Settings → Pendant auto-on) is off by default, has its own trigger level, and never sends ON
  while the pendant reports state 2 (locked). Bench use only until ozone has been measured.
- App lock: the PIN is stored only as a salted, stretched SHA-256 hash in the phone's secure storage.
- The ionizer switch asks for confirmation, then sends a 10-minute auto-off command. The pendant
  firmware must enforce the lockout itself; the app only requests.

## What's new in v0.4.1
- Dark theme by default.
- Settings → Pendant light: live animated pendant preview, Single LED / RGB ring, ring colour, brightness and light patterns (sent to the pendant over b7e10013).
- Devices → Hardware: pendant and pod drawings with battery %, rough time left and a colour bar. The Connected list shows only the connection state.
- Settings → Website (link coming soon, set `DataHub.websiteUrl`) and Settings → Feedback (rating, type, comment; saved on the phone and copyable).
- Pod labels: DHT11 and GP2Y1014AU0F. Pod firmware set to DHT11.
