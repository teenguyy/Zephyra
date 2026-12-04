import 'dart:math';

enum LinkState { disconnected, scanning, connecting, connected }

enum IonState { off, on, lockedOut, unknown }

enum DustLevel { low, moderate, high, unknown }

extension DustLevelText on DustLevel {
  String get label => switch (this) {
        DustLevel.low => 'Low',
        DustLevel.moderate => 'Moderate',
        DustLevel.high => 'High',
        DustLevel.unknown => 'No data',
      };
}

/// One combined snapshot of the pod's readings.
class Reading {
  final DateTime time;
  final double? tempC;
  final double? humidity; // % RH
  final double? dustIndex; // indicative, uncalibrated estimate from firmware
  final int? dustMv; // raw sensor millivolts

  const Reading({
    required this.time,
    this.tempC,
    this.humidity,
    this.dustIndex,
    this.dustMv,
  });

  Map<String, dynamic> toJson() => {
        't': time.millisecondsSinceEpoch,
        'c': tempC,
        'h': humidity,
        'd': dustIndex,
      };

  static Reading fromJson(Map<String, dynamic> j) => Reading(
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        tempC: (j['c'] as num?)?.toDouble(),
        humidity: (j['h'] as num?)?.toDouble(),
        dustIndex: (j['d'] as num?)?.toDouble(),
      );
}

/// Values calculated from temperature and humidity.
class Derived {
  /// Dew point (Magnus formula), degC.
  static double? dewPointC(double? t, double? rh) {
    if (t == null || rh == null || rh <= 0) return null;
    const b = 17.62, c = 243.12;
    final g = log(rh / 100.0) + b * t / (c + t);
    return c * g / (b - g);
  }

  /// "Feels like" temperature (NOAA heat index), degC.
  static double? feelsLikeC(double? t, double? rh) {
    if (t == null || rh == null) return null;
    final f = t * 9 / 5 + 32;
    double hi = 0.5 * (f + 61.0 + ((f - 68.0) * 1.2) + (rh * 0.094));
    if ((hi + f) / 2 >= 80) {
      hi = -42.379 +
          2.04901523 * f +
          10.14333127 * rh -
          0.22475541 * f * rh -
          0.00683783 * f * f -
          0.05481717 * rh * rh +
          0.00122874 * f * f * rh +
          0.00085282 * f * rh * rh -
          0.00000199 * f * f * rh * rh;
    }
    return (hi - 32) * 5 / 9;
  }

  static String comfort(double? rh) {
    if (rh == null) return '--';
    if (rh < 30) return 'Dry';
    if (rh <= 60) return 'Comfortable';
    if (rh <= 70) return 'Humid';
    return 'Very humid';
  }
}
