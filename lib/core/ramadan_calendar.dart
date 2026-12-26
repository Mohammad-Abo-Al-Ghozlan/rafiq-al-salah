import 'dates.dart';

/// When Ramadan starts, as published in the content manifest, plus the user's
/// own one-day correction for local moon sighting.
class RamadanCalendar {
  const RamadanCalendar({
    required this.hijriYear,
    required this.publishedStart,
    required this.confirmed,
    this.days = 30,
    this.userOffset = 0,
  });

  factory RamadanCalendar.fromJson(Map<String, dynamic> json) {
    final year = json['hijriYear'];
    final start = json['startDate'];
    final confirmed = json['confirmed'];
    final days = json['days'] ?? 30;
    if (year is! int || start is! String || confirmed is! bool) {
      throw const FormatException('Invalid ramadan block');
    }
    if (days != 29 && days != 30) {
      throw const FormatException('Ramadan must have 29 or 30 days');
    }
    return RamadanCalendar(
      hijriYear: year,
      publishedStart: parseDateKey(start),
      confirmed: confirmed,
      days: days as int,
    );
  }

  final int hijriYear;
  final DateTime publishedStart;
  final bool confirmed;
  final int days;
  final int userOffset;

  DateTime get start => addDays(publishedStart, userOffset);

  RamadanCalendar withOffset(int offset) => RamadanCalendar(
    hijriYear: hijriYear,
    publishedStart: publishedStart,
    confirmed: confirmed,
    days: days,
    userOffset: offset,
  );

  /// The Ramadan day (1 to [days]) for a civil date, or null outside Ramadan.
  int? dayOn(DateTime date) {
    final day = civilDate(date).difference(start).inDays + 1;
    return day >= 1 && day <= days ? day : null;
  }

  /// Days left until Ramadan starts, or null once it has started.
  int? daysUntil(DateTime date) {
    final left = start.difference(civilDate(date)).inDays;
    return left > 0 ? left : null;
  }

  Map<String, dynamic> toJson() => {
    'hijriYear': hijriYear,
    'startDate': dateKey(publishedStart),
    'confirmed': confirmed,
    'days': days,
  };
}
