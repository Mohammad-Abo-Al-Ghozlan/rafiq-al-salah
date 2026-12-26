import '../prayer_times/domain/prayer.dart';
import '../prayer_times/domain/prayer_schedule.dart';

enum HeroKind { iftar, fajr, prayer }

/// What the large countdown on the home screen shows.
class HeroState {
  const HeroState({
    required this.kind,
    required this.prayer,
    required this.time,
    required this.remaining,
    required this.progress,
  });

  final HeroKind kind;
  final Prayer prayer;
  final DateTime time;

  /// Rounded up to a full minute, so it never shows 00:00 too early.
  final Duration remaining;

  /// 0 to 1 within the current waiting period.
  final double progress;

  static HeroState? at(DateTime now, PrayerSchedule schedule) {
    final next = schedule.next(now);
    if (next == null) return null;
    final date = schedule.dateOf(now);
    final fasting = schedule.ramadan.dayOn(date) != null;
    final day = schedule.day(date);

    if (fasting && day != null) {
      final fajr = day[Prayer.fajr];
      final maghrib = day[Prayer.maghrib];
      if (!now.isBefore(fajr) && now.isBefore(maghrib)) {
        return _build(HeroKind.iftar, Prayer.maghrib, now, fajr, maghrib);
      }
    }
    final from = schedule.current(now)?.time ?? now;
    final nextIsFastingDay = schedule.ramadan.dayOn(next.date) != null;
    final kind = next.prayer == Prayer.fajr && nextIsFastingDay
        ? HeroKind.fajr
        : HeroKind.prayer;
    return _build(kind, next.prayer, now, from, next.time);
  }

  static HeroState _build(
    HeroKind kind,
    Prayer prayer,
    DateTime now,
    DateTime from,
    DateTime to,
  ) {
    final total = to.difference(from).inSeconds;
    final left = to.difference(now).inSeconds;
    return HeroState(
      kind: kind,
      prayer: prayer,
      time: to,
      remaining: Duration(minutes: (left / 60).ceil()),
      progress: total <= 0 ? 0 : (1 - left / total).clamp(0.0, 1.0),
    );
  }
}
