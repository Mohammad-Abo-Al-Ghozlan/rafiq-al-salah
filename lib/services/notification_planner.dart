import '../app/strings.dart';
import '../core/dates.dart';
import '../features/my_duas/my_dua.dart';
import '../features/prayer_times/domain/prayer.dart';
import '../features/prayer_times/domain/prayer_schedule.dart';
import '../features/settings/app_settings.dart';

/// Where a tapped notification leads. Stored as the notification payload.
enum AppRoute {
  home,
  afterSalah,
  myDuas,
  quiz;

  static AppRoute? tryParse(String? value) {
    for (final route in values) {
      if (route.name == value) return route;
    }
    return null;
  }
}

class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    required this.route,
  });

  final int id;

  /// UTC.
  final DateTime time;
  final String title;
  final String body;
  final AppRoute route;
}

/// Decides which notifications should exist. Pure: same input, same plan.
abstract final class NotificationPlanner {
  static const int horizonDays = 7;

  /// iOS silently drops everything after 64 pending notifications.
  static const int maxPending = 64;

  static const int _quizHour = 21;
  static const int _quizMinute = 30;
  static const Duration _beforeIftar = Duration(minutes: 15);
  static const Duration _afterAdhan = Duration(minutes: 5);
  static const Duration _fridayLastHour = Duration(hours: 1);
  static const int _slotsPerDay = 16;
  static const int _keepAliveId = 1;

  static List<PlannedNotification> plan({
    required DateTime now,
    required PrayerSchedule schedule,
    required AppSettings settings,
    required Set<DuaMoment> duaMoments,
    required Set<int> quizDays,
    required Set<int> answeredQuizDays,
  }) {
    final today = schedule.dateOf(now);
    final horizon = now.add(const Duration(days: horizonDays));
    final planned = <PlannedNotification>[];

    // Starts yesterday because its night continues into today.
    for (var offset = -1; offset < horizonDays; offset++) {
      final date = addDays(today, offset);
      final day = schedule.day(date);
      if (day == null) continue;
      final ramadanDay = schedule.ramadan.dayOn(date);

      void add(int slot, DateTime time, String title, String body, AppRoute to) {
        if (!time.isAfter(now) || time.isAfter(horizon)) return;
        planned.add(
          PlannedNotification(
            id: (offset + 2) * _slotsPerDay + slot,
            time: time,
            title: title,
            body: body,
            route: to,
          ),
        );
      }

      for (final (slot, prayer) in Prayer.obligatory.indexed) {
        if (!settings.prayerAlerts.contains(prayer)) continue;
        final isIftar = prayer == Prayer.maghrib && ramadanDay != null;
        add(
          slot,
          day[prayer],
          isIftar ? S.iftarAlertTitle : S.prayerAlertTitle(prayer),
          isIftar ? S.iftarAlertBody : S.prayerAlertBody,
          isIftar ? AppRoute.home : AppRoute.afterSalah,
        );
      }

      if (ramadanDay != null && settings.suhoorAlert) {
        add(
          5,
          day[Prayer.fajr].subtract(
            Duration(minutes: settings.suhoorLeadMinutes),
          ),
          S.suhoorAlertTitle,
          S.suhoorAlertBody(settings.suhoorLeadMinutes),
          AppRoute.home,
        );
      }

      if (settings.quizAlert &&
          ramadanDay != null &&
          quizDays.contains(ramadanDay) &&
          !answeredQuizDays.contains(ramadanDay)) {
        final time = schedule.localTime(date, _quizHour, _quizMinute);
        add(6, time, S.quizAlertTitle, S.quizAlertBody, AppRoute.quiz);
      }

      if (settings.duaAlerts) {
        for (final moment in duaMoments) {
          final time = switch (moment) {
            DuaMoment.beforeIftar =>
              ramadanDay == null
                  ? null
                  : day[Prayer.maghrib].subtract(_beforeIftar),
            DuaMoment.lastThird => schedule.lastThirdOfNight(date),
            DuaMoment.afterAdhan => day[Prayer.dhuhr].add(_afterAdhan),
            DuaMoment.fridayLastHour =>
              date.weekday == DateTime.friday
                  ? day[Prayer.maghrib].subtract(_fridayLastHour)
                  : null,
          };
          if (time == null) continue;
          add(
            7 + moment.index,
            time,
            S.duaMoment(moment),
            S.duaAlertBody,
            AppRoute.myDuas,
          );
        }
      }
    }

    if (planned.isEmpty) return const [];
    planned.sort((a, b) => a.time.compareTo(b.time));
    final kept = planned.take(maxPending - 1).toList();
    return [
      ...kept,
      // Without push messages, this is the only way to reach someone who has
      // not opened the app since the plan ran out.
      PlannedNotification(
        id: _keepAliveId,
        time: kept.last.time.add(const Duration(minutes: 10)),
        title: S.keepAliveTitle,
        body: S.keepAliveBody,
        route: AppRoute.home,
      ),
    ];
  }
}
