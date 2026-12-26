import 'package:flutter_test/flutter_test.dart';
import 'package:ramadan_app/core/ramadan_calendar.dart';
import 'package:ramadan_app/features/home/hero_state.dart';
import 'package:ramadan_app/features/my_duas/my_dua.dart';
import 'package:ramadan_app/features/prayer_times/data/cities.dart';
import 'package:ramadan_app/features/prayer_times/domain/calculation_method.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer_schedule.dart';
import 'package:ramadan_app/features/settings/app_settings.dart';
import 'package:ramadan_app/services/notification_planner.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  final ramadan = RamadanCalendar(
    hijriYear: 1448,
    publishedStart: DateTime.utc(2027, 2, 8),
    confirmed: true,
  );

  PrayerSchedule schedule() => PrayerSchedule(
    place: defaultPlace,
    method: CalculationMethod.egyptian,
    hanafiAsr: false,
    adjustments: const {},
    ramadan: ramadan,
  );

  DateTime beirut(int month, int day, int hour, [int minute = 0]) =>
      tz.TZDateTime(
        tz.getLocation('Asia/Beirut'),
        2027,
        month,
        day,
        hour,
        minute,
      ).toUtc();

  test('every bundled city has a known time zone', () {
    for (final city in cities) {
      expect(() => tz.getLocation(city.timeZone), returnsNormally);
    }
  });

  group('RamadanCalendar', () {
    test('counts days and respects the user correction', () {
      expect(ramadan.dayOn(DateTime.utc(2027, 2, 7)), isNull);
      expect(ramadan.dayOn(DateTime.utc(2027, 2, 8)), 1);
      expect(ramadan.dayOn(DateTime.utc(2027, 3, 9)), 30);
      expect(ramadan.dayOn(DateTime.utc(2027, 3, 10)), isNull);
      expect(ramadan.withOffset(1).dayOn(DateTime.utc(2027, 2, 8)), isNull);
      expect(ramadan.daysUntil(DateTime.utc(2027, 2, 6)), 2);
      expect(ramadan.daysUntil(DateTime.utc(2027, 2, 8)), isNull);
    });

    test('rejects bad input', () {
      expect(
        () => RamadanCalendar.fromJson({
          'hijriYear': 1448,
          'startDate': '2027-02-30',
          'confirmed': true,
        }),
        throwsFormatException,
      );
    });
  });

  group('PrayerSchedule', () {
    test('next prayer after Isha is Fajr of the next day', () {
      final next = schedule().next(beirut(2, 10, 23))!;
      expect(next.prayer, Prayer.fajr);
      expect(next.date, DateTime.utc(2027, 2, 11));
    });

    test('before Fajr the current prayer is Isha of yesterday', () {
      final current = schedule().current(beirut(2, 10, 2))!;
      expect(current.prayer, Prayer.isha);
      expect(current.date, DateTime.utc(2027, 2, 9));
    });

    test('last third of the night starts after midnight', () {
      final start = schedule().lastThirdOfNight(DateTime.utc(2027, 2, 10))!;
      final local = schedule().toLocal(start);
      expect(local.day, 11);
      expect(local.hour, inInclusiveRange(0, 2));
    });
  });

  group('HeroState', () {
    test('counts down to iftar while fasting', () {
      final hero = HeroState.at(beirut(2, 10, 12), schedule())!;
      expect(hero.kind, HeroKind.iftar);
      expect(hero.prayer, Prayer.maghrib);
      expect(hero.progress, inInclusiveRange(0.4, 0.7));
    });

    test('counts down to the next prayer outside Ramadan', () {
      final hero = HeroState.at(beirut(1, 10, 12, 30), schedule())!;
      expect(hero.kind, HeroKind.prayer);
      expect(hero.prayer, Prayer.asr);
    });

    test('the night before the first fast leads to Fajr', () {
      final hero = HeroState.at(beirut(2, 7, 23), schedule())!;
      expect(hero.kind, HeroKind.fajr);
    });
  });

  group('NotificationPlanner', () {
    List<PlannedNotification> plan({
      required DateTime now,
      AppSettings settings = const AppSettings(),
      Set<DuaMoment> moments = const {},
      Set<int> answered = const {},
    }) => NotificationPlanner.plan(
      now: now,
      schedule: schedule(),
      settings: settings,
      duaMoments: moments,
      quizDays: {for (var day = 1; day <= 30; day++) day},
      answeredQuizDays: answered,
    );

    test('stays under the iOS limit with everything on', () {
      final result = plan(
        now: beirut(2, 10, 3),
        moments: DuaMoment.values.toSet(),
      );
      expect(result.length, lessThanOrEqualTo(NotificationPlanner.maxPending));
      expect(result.map((item) => item.id).toSet(), hasLength(result.length));
      expect(result.every((item) => item.time.isAfter(beirut(2, 10, 3))), isTrue);
    });

    test('plans 7 days of prayer, suhoor and quiz plus one reminder', () {
      final result = plan(now: beirut(2, 10, 0, 1));
      expect(result, hasLength(7 * 7 + 1));
      expect(
        result.where((item) => item.route == AppRoute.quiz),
        hasLength(7),
      );
    });

    test('has no suhoor, iftar or quiz outside Ramadan', () {
      final result = plan(now: beirut(1, 10, 0, 1));
      expect(result, hasLength(7 * 5 + 1));
      expect(result.any((item) => item.route == AppRoute.quiz), isFalse);
    });

    test('skips a quiz that was already answered', () {
      final result = plan(now: beirut(2, 10, 0, 1), answered: {3});
      expect(result.where((item) => item.route == AppRoute.quiz), hasLength(6));
    });

    test('includes the last third of a night that already began', () {
      final now = beirut(2, 10, 0, 1);
      final result = plan(now: now, moments: {DuaMoment.lastThird});
      final first = result.firstWhere((item) => item.route == AppRoute.myDuas);
      expect(first.time.difference(now).inHours, lessThan(3));
    });

    test('is empty when every reminder is off', () {
      final result = plan(
        now: beirut(2, 10, 3),
        settings: const AppSettings(
          prayerAlerts: {},
          suhoorAlert: false,
          quizAlert: false,
          duaAlerts: false,
        ),
        moments: DuaMoment.values.toSet(),
      );
      expect(result, isEmpty);
    });
  });
}
