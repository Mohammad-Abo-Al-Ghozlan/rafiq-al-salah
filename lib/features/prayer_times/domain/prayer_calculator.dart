import 'dart:math' as math;

import 'calculation_method.dart';
import 'prayer.dart';

/// Computes prayer times from the position of the sun.
///
/// Uses the US Naval Observatory low-precision solar formulas (about 0.01
/// degree), and re-evaluates the sun at each event instead of once per day.
class PrayerCalculator {
  const PrayerCalculator();

  static const double _horizon = -0.833;

  /// Returns null where the sun does not rise or set on [date].
  PrayerDay? compute({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalculationMethod method,
    bool hanafiAsr = false,
    bool isRamadan = false,
    Map<Prayer, int> adjustments = const {},
  }) {
    final sun = _SunEvents(date, latitude, longitude);

    final sunrise = sun.at(altitude: (_) => _horizon, rising: true, guess: 6);
    final sunset = sun.at(altitude: (_) => _horizon, rising: false, guess: 18);
    final shadow = hanafiAsr ? 2.0 : 1.0;
    final asr = sun.at(
      altitude: (declination) =>
          _degrees(math.atan(1 / (shadow + _tan((latitude - declination).abs())))),
      rising: false,
      guess: 15,
    );
    if (sunrise == null || sunset == null || asr == null) return null;

    // At high latitudes twilight may never end. Fall back to the middle of
    // the night, which is the usual convention.
    final halfNight = (24 - (sunset - sunrise)) / 2;

    final fajrLimit = sunrise - halfNight;
    var fajr = sun.at(
      altitude: (_) => -method.fajrAngle,
      rising: true,
      guess: 5,
    );
    if (fajr == null || fajr < fajrLimit) fajr = fajrLimit;

    var maghrib = sunset;
    final maghribAngle = method.maghribAngle;
    if (maghribAngle != null) {
      final angled = sun.at(
        altitude: (_) => -maghribAngle,
        rising: false,
        guess: 18,
      );
      if (angled != null) maghrib = angled;
    }

    final double isha;
    final ishaAngle = method.ishaAngle;
    if (ishaAngle == null) {
      final minutes = isRamadan
          ? method.ramadanIshaMinutes ?? method.ishaMinutes!
          : method.ishaMinutes!;
      isha = maghrib + minutes / 60;
    } else {
      final ishaLimit = sunset + halfNight;
      final angled = sun.at(
        altitude: (_) => -ishaAngle,
        rising: false,
        guess: 20,
      );
      isha = angled == null || angled > ishaLimit ? ishaLimit : angled;
    }

    final hours = <Prayer, double>{
      Prayer.fajr: fajr,
      Prayer.sunrise: sunrise,
      Prayer.dhuhr: sun.noon(),
      Prayer.asr: asr,
      Prayer.maghrib: maghrib,
      Prayer.isha: isha,
    };
    final midnight = DateTime.utc(date.year, date.month, date.day);
    return PrayerDay(
      date: midnight,
      times: {
        for (final MapEntry(key: prayer, value: hour) in hours.entries)
          prayer: midnight.add(
            Duration(
              minutes:
                  (hour * 60 + 0.5).floor() +
                  (method.offsets[prayer] ?? 0) +
                  (adjustments[prayer] ?? 0),
            ),
          ),
      },
    );
  }
}

/// Sun events of one date, as hours from midnight UTC of that date.
class _SunEvents {
  _SunEvents(DateTime date, this.latitude, this.longitude)
    : _daysFromEpoch =
          DateTime.utc(date.year, date.month, date.day)
              .difference(DateTime.utc(2000))
              .inDays -
          0.5;

  final double latitude;
  final double longitude;

  /// Days since the J2000 epoch (2000-01-01 12:00 UTC) at midnight.
  final double _daysFromEpoch;

  double noon() {
    var hour = 12 - longitude / 15;
    for (var i = 0; i < 3; i++) {
      hour = 12 - longitude / 15 - _sun(hour).equationOfTime;
    }
    return hour;
  }

  double? at({
    required double Function(double declination) altitude,
    required bool rising,
    required double guess,
  }) {
    var hour = guess - longitude / 15;
    for (var i = 0; i < 4; i++) {
      final sun = _sun(hour);
      final cosine =
          (_sin(altitude(sun.declination)) -
              _sin(latitude) * _sin(sun.declination)) /
          (_cos(latitude) * _cos(sun.declination));
      if (cosine.isNaN || cosine.abs() > 1) return null;
      final angle = _degrees(math.acos(cosine)) / 15;
      final transit = 12 - longitude / 15 - sun.equationOfTime;
      hour = rising ? transit - angle : transit + angle;
    }
    return hour;
  }

  ({double declination, double equationOfTime}) _sun(double hour) {
    final d = _daysFromEpoch + hour / 24;
    final anomaly = 357.529 + 0.98560028 * d;
    final meanLongitude = (280.459 + 0.98564736 * d) % 360;
    final longitude =
        meanLongitude + 1.915 * _sin(anomaly) + 0.020 * _sin(2 * anomaly);
    final obliquity = 23.439 - 0.00000036 * d;
    final ascension =
        _degrees(
          math.atan2(_cos(obliquity) * _sin(longitude), _cos(longitude)),
        ) /
        15;
    return (
      declination: _degrees(math.asin(_sin(obliquity) * _sin(longitude))),
      equationOfTime: (meanLongitude / 15 - ascension + 12) % 24 - 12,
    );
  }
}

double _radians(double degrees) => degrees * math.pi / 180;
double _degrees(double radians) => radians * 180 / math.pi;
double _sin(double degrees) => math.sin(_radians(degrees));
double _cos(double degrees) => math.cos(_radians(degrees));
double _tan(double degrees) => math.tan(_radians(degrees));
