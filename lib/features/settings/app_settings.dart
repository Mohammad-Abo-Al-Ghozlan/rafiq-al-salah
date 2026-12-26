import '../prayer_times/data/cities.dart';
import '../prayer_times/domain/calculation_method.dart';
import '../prayer_times/domain/place.dart';
import '../prayer_times/domain/prayer.dart';

/// Which set of adhkar is shown.
enum Tradition {
  sunni,
  jafari;

  static Tradition? tryParse(Object? value) {
    for (final tradition in values) {
      if (tradition.name == value) return tradition;
    }
    return null;
  }
}

enum AppThemeMode {
  system,
  night,
  dawn;

  static AppThemeMode? tryParse(Object? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return null;
  }
}

class AppSettings {
  const AppSettings({
    this.onboarded = false,
    this.place = defaultPlace,
    this.tradition = Tradition.sunni,
    this.method = CalculationMethod.egyptian,
    this.hanafiAsr = false,
    this.adjustments = const {},
    this.prayerAlerts = const {
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    },
    this.suhoorAlert = true,
    this.suhoorLeadMinutes = 45,
    this.duaAlerts = true,
    this.quizAlert = true,
    this.themeMode = AppThemeMode.night,
    this.duaTextSize = 28,
    this.ramadanOffset = 0,
  });

  /// Unknown or damaged values fall back to defaults one by one, so a bad
  /// field never costs the user the rest of the settings.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    final adjustments = <Prayer, int>{};
    final rawAdjustments = json['adjustments'];
    if (rawAdjustments is Map) {
      for (final entry in rawAdjustments.entries) {
        final prayer = Prayer.tryParse(entry.key);
        final minutes = entry.value;
        if (prayer != null && minutes is int) {
          adjustments[prayer] = minutes.clamp(-maxAdjustment, maxAdjustment);
        }
      }
    }
    final rawAlerts = json['prayerAlerts'];
    final size = json['duaTextSize'];
    final lead = json['suhoorLeadMinutes'];
    final offset = json['ramadanOffset'];
    return AppSettings(
      onboarded: json['onboarded'] == true,
      place: Place.tryParse(json['place']) ?? defaults.place,
      tradition: Tradition.tryParse(json['tradition']) ?? defaults.tradition,
      method: CalculationMethod.tryParse(json['method']) ?? defaults.method,
      hanafiAsr: json['hanafiAsr'] == true,
      adjustments: adjustments,
      prayerAlerts: rawAlerts is List
          ? rawAlerts.map(Prayer.tryParse).whereType<Prayer>().toSet()
          : defaults.prayerAlerts,
      suhoorAlert: json['suhoorAlert'] != false,
      suhoorLeadMinutes: lead is int && suhoorLeadOptions.contains(lead)
          ? lead
          : defaults.suhoorLeadMinutes,
      duaAlerts: json['duaAlerts'] != false,
      quizAlert: json['quizAlert'] != false,
      themeMode: AppThemeMode.tryParse(json['themeMode']) ?? defaults.themeMode,
      duaTextSize: size is num
          ? size.toDouble().clamp(minDuaSize, maxDuaSize)
          : defaults.duaTextSize,
      ramadanOffset: offset is int ? offset.clamp(-1, 1) : 0,
    );
  }

  static const int maxAdjustment = 30;
  static const double minDuaSize = 22;
  static const double maxDuaSize = 40;
  static const List<int> suhoorLeadOptions = [15, 30, 45, 60, 90];

  final bool onboarded;
  final Place place;
  final Tradition tradition;
  final CalculationMethod method;
  final bool hanafiAsr;
  final Map<Prayer, int> adjustments;
  final Set<Prayer> prayerAlerts;
  final bool suhoorAlert;
  final int suhoorLeadMinutes;
  final bool duaAlerts;
  final bool quizAlert;
  final AppThemeMode themeMode;
  final double duaTextSize;
  final int ramadanOffset;

  AppSettings copyWith({
    bool? onboarded,
    Place? place,
    Tradition? tradition,
    CalculationMethod? method,
    bool? hanafiAsr,
    Map<Prayer, int>? adjustments,
    Set<Prayer>? prayerAlerts,
    bool? suhoorAlert,
    int? suhoorLeadMinutes,
    bool? duaAlerts,
    bool? quizAlert,
    AppThemeMode? themeMode,
    double? duaTextSize,
    int? ramadanOffset,
  }) => AppSettings(
    onboarded: onboarded ?? this.onboarded,
    place: place ?? this.place,
    tradition: tradition ?? this.tradition,
    method: method ?? this.method,
    hanafiAsr: hanafiAsr ?? this.hanafiAsr,
    adjustments: adjustments ?? this.adjustments,
    prayerAlerts: prayerAlerts ?? this.prayerAlerts,
    suhoorAlert: suhoorAlert ?? this.suhoorAlert,
    suhoorLeadMinutes: suhoorLeadMinutes ?? this.suhoorLeadMinutes,
    duaAlerts: duaAlerts ?? this.duaAlerts,
    quizAlert: quizAlert ?? this.quizAlert,
    themeMode: themeMode ?? this.themeMode,
    duaTextSize: duaTextSize ?? this.duaTextSize,
    ramadanOffset: ramadanOffset ?? this.ramadanOffset,
  );

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'place': place.toJson(),
    'tradition': tradition.name,
    'method': method.name,
    'hanafiAsr': hanafiAsr,
    'adjustments': {
      for (final entry in adjustments.entries) entry.key.name: entry.value,
    },
    'prayerAlerts': [for (final prayer in prayerAlerts) prayer.name],
    'suhoorAlert': suhoorAlert,
    'suhoorLeadMinutes': suhoorLeadMinutes,
    'duaAlerts': duaAlerts,
    'quizAlert': quizAlert,
    'themeMode': themeMode.name,
    'duaTextSize': duaTextSize,
    'ramadanOffset': ramadanOffset,
  };
}
