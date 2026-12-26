/// A calendar date without a time, stored as midnight UTC so that arithmetic
/// is never affected by daylight saving changes.
DateTime civilDate(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

String two(int value) => value.toString().padLeft(2, '0');

String dateKey(DateTime date) =>
    '${date.year}-${two(date.month)}-${two(date.day)}';

/// Parses a strict `yyyy-MM-dd` date. Throws [FormatException] otherwise.
DateTime parseDateKey(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('Invalid date', value);
  final date = DateTime.utc(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  if (dateKey(date) != value) throw FormatException('Invalid date', value);
  return date;
}
