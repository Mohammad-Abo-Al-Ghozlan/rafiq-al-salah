/// When a saved du'a should be brought back to the user.
enum DuaMoment {
  beforeIftar,
  lastThird,
  afterAdhan,
  fridayLastHour;

  static DuaMoment? tryParse(Object? value) {
    for (final moment in values) {
      if (moment.name == value) return moment;
    }
    return null;
  }
}

class MyDua {
  const MyDua({
    required this.id,
    required this.text,
    required this.moment,
    required this.createdAt,
  });

  static const int maxLength = 1000;

  final String id;
  final String text;

  /// Null means no reminder.
  final DuaMoment? moment;
  final DateTime createdAt;
}
