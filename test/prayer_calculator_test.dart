import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ramadan_app/core/dates.dart';
import 'package:ramadan_app/features/prayer_times/domain/calculation_method.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  group('matches published timetables', () {
    final json =
        jsonDecode(File('test/fixtures/prayer_times.json').readAsStringSync())
            as Map<String, dynamic>;
    for (final raw in json['places'] as List<dynamic>) {
      final place = raw as Map<String, dynamic>;
      test(place['name'] as String, () {
        final location = tz.getLocation(place['timeZone'] as String);
        for (final rawDay in place['days'] as List<dynamic>) {
          final expected = rawDay as Map<String, dynamic>;
          final date = parseDateKey(expected['date'] as String);
          final actual = const PrayerCalculator().compute(
            date: date,
            latitude: (place['latitude'] as num).toDouble(),
            longitude: (place['longitude'] as num).toDouble(),
            method: CalculationMethod.tryParse(place['method'])!,
          )!;
          for (final prayer in Prayer.values) {
            final parts = (expected[prayer.name] as String).split(':');
            final wanted = tz.TZDateTime(
              location,
              date.year,
              date.month,
              date.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );
            expect(
              actual[prayer].difference(wanted).inMinutes.abs(),
              lessThanOrEqualTo(place['toleranceMinutes'] as int),
              reason: '${expected['date']} ${prayer.name}',
            );
          }
        }
      });
    }
  });

  PrayerDay sidon(
    CalculationMethod method, {
    bool hanafi = false,
    bool ramadan = false,
    Map<Prayer, int> adjustments = const {},
  }) => const PrayerCalculator().compute(
    date: DateTime.utc(2027, 2, 12),
    latitude: 33.5571,
    longitude: 35.3729,
    method: method,
    hanafiAsr: hanafi,
    isRamadan: ramadan,
    adjustments: adjustments,
  )!;

  test('Jafari Maghrib is later than sunset', () {
    final sunset = sidon(CalculationMethod.egyptian)[Prayer.maghrib];
    final jafari = sidon(CalculationMethod.jafari)[Prayer.maghrib];
    expect(jafari.difference(sunset).inMinutes, inInclusiveRange(12, 20));
  });

  test('Umm al-Qura Isha is 120 minutes after Maghrib in Ramadan', () {
    final day = sidon(CalculationMethod.ummAlQura, ramadan: true);
    expect(
      day[Prayer.isha].difference(day[Prayer.maghrib]),
      const Duration(minutes: 120),
    );
  });

  test('Hanafi Asr is later', () {
    expect(
      sidon(CalculationMethod.egyptian, hanafi: true)[Prayer.asr].isAfter(
        sidon(CalculationMethod.egyptian)[Prayer.asr],
      ),
      isTrue,
    );
  });

  test('user adjustments are added in minutes', () {
    final plain = sidon(CalculationMethod.egyptian);
    final adjusted = sidon(
      CalculationMethod.egyptian,
      adjustments: {Prayer.fajr: -3},
    );
    expect(
      plain[Prayer.fajr].difference(adjusted[Prayer.fajr]),
      const Duration(minutes: 3),
    );
    expect(adjusted[Prayer.isha], plain[Prayer.isha]);
  });

  test('polar night has no times, high latitudes stay in order', () {
    PrayerDay? at(double latitude, DateTime date) =>
        const PrayerCalculator().compute(
          date: date,
          latitude: latitude,
          longitude: 18.9,
          method: CalculationMethod.muslimWorldLeague,
        );
    expect(at(69.6, DateTime.utc(2027, 12, 21)), isNull);
    final summer = at(59.3, DateTime.utc(2027, 6, 21))!;
    for (var i = 1; i < Prayer.values.length; i++) {
      expect(
        summer[Prayer.values[i]].isAfter(summer[Prayer.values[i - 1]]),
        isTrue,
      );
    }
  });
}
