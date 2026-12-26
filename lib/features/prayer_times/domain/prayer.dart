enum Prayer {
  fajr,
  sunrise,
  dhuhr,
  asr,
  maghrib,
  isha;

  /// The five obligatory prayers, without sunrise.
  static const List<Prayer> obligatory = [fajr, dhuhr, asr, maghrib, isha];

  static Prayer? tryParse(Object? value) {
    for (final prayer in values) {
      if (prayer.name == value) return prayer;
    }
    return null;
  }
}

/// Prayer times of one civil date. All instants are UTC.
class PrayerDay {
  const PrayerDay({required this.date, required this.times});

  final DateTime date;
  final Map<Prayer, DateTime> times;

  DateTime operator [](Prayer prayer) => times[prayer]!;
}
