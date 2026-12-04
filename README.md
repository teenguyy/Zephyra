# ZEPHYRA

**A wearable air-care system: a Bluetooth dust/temperature/humidity sensor POD, a negative-ion PENDANT, and a Flutter app that ties them together.**

> Student prototype. Not a medical device; dust readings are not a certified AQI.

## Team

Nupur Shree · Tanishk Choudhary · Ashutosh Yadav · Devanshu Bhargava · Prisha Jaggi

## How it works

```
 Sensor POD  ──BLE readings──▶  ZEPHYRA app  ──BLE command──▶  Ion PENDANT
 (dust, temp,                   (Android,       ◀──BLE state──   (ionizer on/off,
  humidity)                      Flutter)                        30 min auto-off)
```

The phone is the only hub; the POD and PENDANT each connect to the app on their own BLE link.

## Repository layout

```
app/                         Flutter app v0.6.0 (Android): lib/, android/, test/, build_apk.bat
firmware/
  zephyra_pod/               ESP32-C3 firmware for the sensor POD
  zephyra_pendant/           ESP32-C3 firmware for the ion PENDANT
website/                     Next.js website (copy .env.example to .env.local and fill in)
3d/
  pod/                       POD back shell, front cover, separate clip (STL + Bambu 3MF)
  pendant/                   Pendant back shell + domed front (STL + Bambu 3MF)
```

## Features

**App (v0.6.0)**
- Live dust gauge (Low / Moderate / High), temperature, humidity, feels-like, dew point, comfort
- 24-hour history chart, dust alerts and phone notifications
- Scan / connect / auto-reconnect POD and PENDANT over BLE
- Ionizer switch with pendant-confirmed state, optional dust-based auto-on rule
- App lock (PIN / biometrics), light/dark theme, °C/°F, demo mode

**POD firmware** (`ZEPHYRA-POD`)
- Pulses the Sharp GP2Y1010 IR LED and samples its analog output for dust density
- Reads DHT11 temperature/humidity and battery level
- Sends values as BLE notifications; reading interval 15–600 s set from the app, plus read-now

**PENDANT firmware** (`ZEPHYRA-PND`)
- Switches a PK-D12F negative-ion module through a MOSFET (GPIO4) from an MT3608 12 V boost
- Reports state, minutes left and battery (GPIO0 divider) over BLE
- Safety in firmware: boots OFF, max 30 min, OFF on disconnect, 0.3 s soft-start, brownout-restart flag
- Onboard LED (GPIO8): slow blink = waiting, steady = connected, fast = ionizer on

## Hardware

| Part | POD | PENDANT |
| --- | --- | --- |
| ESP32-C3 Super Mini | ✓ | ✓ |
| Sharp GP2Y1010AU0F dust sensor | ✓ | |
| DHT11 (DATA → GPIO10) | ✓ | |
| Li-ion cell + TP4056 USB-C charger | ✓ | ✓ |
| MTS-102 toggle switch | ✓ | ✓ |
| MT3608 boost (12 V) + N-MOSFET | | ✓ |
| PK-D12F ion generator + 2-brush emitter | | ✓ |
| 1N5819 Schottky (rail → ESP32 5V) | | ✓ |

## Build and flash

**Firmware** (Arduino IDE, ESP32 core): open each sketch in `firmware/` from its own folder, select *ESP32C3 Dev Module*, enable *USB CDC On Boot*, upload.

**App**
```
cd app
flutter pub get
flutter build apk --release      # or run build_apk.bat on Windows
```
Output: `app/build/app/outputs/flutter-apk/app-release.apk`

**Website**
```
cd website
npm install
cp .env.example .env.local   # fill in the public values
npm run dev
```

## Enclosures

3D-printed (PETG recommended), Bambu Studio 3MF included.
- POD: inside 90 × 130 × 40 mm, snap-fit front cover with engraved "POD" logo and air slashes, separate belt/pocket clip
- PENDANT: 84 × 117 × 41 mm, domed front, snap-fit with inner collar

## Safety

The ion module outputs about −2 to −6 kV: never open it, keep ~6 mm clear of the emitter. Ion generators can produce ozone; do not wear the pendant near the face until ozone output has been measured.
