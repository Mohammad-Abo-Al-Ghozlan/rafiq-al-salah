import 'prayer.dart';

/// Published calculation conventions. Angles are degrees below the horizon.
enum CalculationMethod {
  egyptian(fajrAngle: 19.5, ishaAngle: 17.5, offsets: {Prayer.dhuhr: 1}),
  muslimWorldLeague(
    fajrAngle: 18,
    ishaAngle: 17,
    offsets: {Prayer.dhuhr: 1},
  ),
  ummAlQura(fajrAngle: 18.5, ishaMinutes: 90, ramadanIshaMinutes: 120),
  dubai(
    fajrAngle: 18.2,
    ishaAngle: 18.2,
    offsets: {
      Prayer.sunrise: -3,
      Prayer.dhuhr: 3,
      Prayer.asr: 3,
      Prayer.maghrib: 3,
    },
  ),
  kuwait(fajrAngle: 18, ishaAngle: 17.5),
  qatar(fajrAngle: 18, ishaMinutes: 90),
  karachi(fajrAngle: 18, ishaAngle: 18, offsets: {Prayer.dhuhr: 1}),
  jafari(fajrAngle: 16, ishaAngle: 14, maghribAngle: 4),
  tehran(fajrAngle: 17.7, ishaAngle: 14, maghribAngle: 4.5);

  const CalculationMethod({
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutes,
    this.ramadanIshaMinutes,
    this.maghribAngle,
    this.offsets = const {},
  });

  final double fajrAngle;

  /// Null when Isha is a fixed interval after Maghrib.
  final double? ishaAngle;
  final int? ishaMinutes;
  final int? ramadanIshaMinutes;

  /// Null when Maghrib is at sunset.
  final double? maghribAngle;

  /// Safety minutes that belong to the convention itself.
  final Map<Prayer, int> offsets;

  static CalculationMethod? tryParse(Object? value) {
    for (final method in values) {
      if (method.name == value) return method;
    }
    return null;
  }
}
