import 'package:timezone/timezone.dart' as tz;

import '../../../core/dates.dart';
import '../../../core/ramadan_calendar.dart';
import 'calculation_method.dart';
import 'place.dart';
import 'prayer.dart';
import 'prayer_calculator.dart';

typedef PrayerMoment = ({Prayer prayer, DateTime time, DateTime date});

/// Answers every "when" question for one place and one set of settings.
/// Instants are UTC; use [toLocal] before showing them.
class PrayerSchedule {
  PrayerSchedule({
    required this.place,
    required this.method,
    required this.hanafiAsr,
    required this.adjustments,
    required this.ramadan,
  }) : location = _resolve(place.timeZone);

  final Place place;
  final CalculationMethod method;
  final bool hanafiAsr;
  final Map<Prayer, int> adjustments;
  final RamadanCalendar ramadan;
  final tz.Location location;

  final Map<String, PrayerDay?> _cache = {};

  static tz.Location _resolve(String timeZone) {
    try {
      return tz.getLocation(timeZone);
    } on tz.LocationNotFoundException {
      return tz.UTC;
    }
  }

  tz.TZDateTime toLocal(DateTime instant) =>
      tz.TZDateTime.from(instant, location);

  DateTime dateOf(DateTime instant) => civilDate(toLocal(instant));

  /// A wall-clock time in this place, as a UTC instant.
  DateTime localTime(DateTime date, int hour, int minute) => tz.TZDateTime(
    location,
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  ).toUtc();

  /// Null where the sun does not rise or set on that date.
  PrayerDay? day(DateTime date) {
    final civil = civilDate(date);
    return _cache.putIfAbsent(
      dateKey(civil),
      () => const PrayerCalculator().compute(
        date: civil,
        latitude: place.latitude,
        longitude: place.longitude,
        method: method,
        hanafiAsr: hanafiAsr,
        isRamadan: ramadan.dayOn(civil) != null,
        adjustments: adjustments,
      ),
    );
  }

  /// The next obligatory prayer strictly after [now].
  PrayerMoment? next(DateTime now) {
    final today = dateOf(now);
    for (final date in [today, addDays(today, 1)]) {
      final times = day(date);
      if (times == null) continue;
      for (final prayer in Prayer.obligatory) {
        if (times[prayer].isAfter(now)) {
          return (prayer: prayer, time: times[prayer], date: date);
        }
      }
    }
    return null;
  }

  /// The obligatory prayer whose time started most recently.
  PrayerMoment? current(DateTime now) {
    final today = dateOf(now);
    for (final date in [today, addDays(today, -1)]) {
      final times = day(date);
      if (times == null) continue;
      for (final prayer in Prayer.obligatory.reversed) {
        if (!times[prayer].isAfter(now)) {
          return (prayer: prayer, time: times[prayer], date: date);
        }
      }
    }
    return null;
  }

  /// Start of the last third of the night that begins at Maghrib of [date].
  DateTime? lastThirdOfNight(DateTime date) {
    final maghrib = day(date)?[Prayer.maghrib];
    final fajr = day(addDays(date, 1))?[Prayer.fajr];
    if (maghrib == null || fajr == null) return null;
    return fajr.subtract(fajr.difference(maghrib) ~/ 3);
  }
}
