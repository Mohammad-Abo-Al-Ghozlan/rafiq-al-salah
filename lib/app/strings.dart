import '../features/content/domain/content_models.dart';
import '../features/my_duas/my_dua.dart';
import '../features/prayer_times/domain/calculation_method.dart';
import '../features/prayer_times/domain/prayer.dart';
import '../features/settings/app_settings.dart';

/// Texts shared between screens and notifications. Text used by one screen
/// only stays in that screen.
abstract final class S {
  static const String home = 'الرئيسية';
  static const String times = 'المواقيت';
  static const String adhkar = 'الأدعية';
  static const String myDuas = 'أدعيتي';
  static const String more = 'المزيد';
  static const String afterSalah = 'أذكار بعد الصلاة';
  static const String quiz = 'سؤال اليوم';
  static const String contact = 'تواصل معنا';
  static const String settings = 'الإعدادات';
  static const String about = 'عن التطبيق والخصوصية';
  static const String close = 'إغلاق';
  static const String save = 'حفظ';
  static const String retry = 'إعادة المحاولة';
  static const String loadError = 'تعذّر تحميل البيانات';
  static const String noTimes = 'لا يمكن حساب المواقيت لهذا الموقع اليوم.';

  static const String channelName = 'التذكيرات';
  static const String channelDescription = 'مواقيت الصلاة والأدعية وسؤال اليوم';
  static const String prayerAlertBody = 'حيّ على الصلاة';
  static const String iftarAlertTitle = 'حان وقت الإفطار';
  static const String iftarAlertBody = 'تقبّل الله صيامك';
  static const String suhoorAlertTitle = 'وقت السحور';
  static const String quizAlertTitle = 'سؤال اليوم بانتظارك';
  static const String quizAlertBody = 'سؤال واحد يكفي للحفاظ على سلسلتك';
  static const String duaAlertBody = 'لديك أدعية محفوظة لهذا الوقت';
  static const String keepAliveTitle = 'افتح التطبيق لمتابعة التذكيرات';
  static const String keepAliveBody = 'التذكيرات القادمة تُجهَّز عند فتح التطبيق';

  static String prayer(Prayer prayer) => switch (prayer) {
    Prayer.fajr => 'الفجر',
    Prayer.sunrise => 'الشروق',
    Prayer.dhuhr => 'الظهر',
    Prayer.asr => 'العصر',
    Prayer.maghrib => 'المغرب',
    Prayer.isha => 'العشاء',
  };

  static String prayerAlertTitle(Prayer value) =>
      'حان وقت صلاة ${prayer(value)}';

  static String suhoorAlertBody(int minutes) =>
      'بقي $minutes دقيقة على أذان الفجر';

  static String duaMoment(DuaMoment moment) => switch (moment) {
    DuaMoment.beforeIftar => 'قبل الإفطار',
    DuaMoment.lastThird => 'الثلث الأخير من الليل',
    DuaMoment.afterAdhan => 'بعد أذان الظهر',
    DuaMoment.fridayLastHour => 'آخر ساعة من الجمعة',
  };

  static String category(DhikrCategory category) => switch (category) {
    DhikrCategory.ramadan => 'رمضان',
    DhikrCategory.afterSalah => 'بعد الصلاة',
    DhikrCategory.quran => 'من القرآن',
    DhikrCategory.general => 'أدعية عامة',
  };

  static String tradition(Tradition tradition) => switch (tradition) {
    Tradition.sunni => 'سنّي',
    Tradition.jafari => 'جعفري',
  };

  static String method(CalculationMethod method) => switch (method) {
    CalculationMethod.egyptian => 'الهيئة المصرية العامة للمساحة',
    CalculationMethod.muslimWorldLeague => 'رابطة العالم الإسلامي',
    CalculationMethod.ummAlQura => 'أم القرى، مكة المكرمة',
    CalculationMethod.dubai => 'دبي',
    CalculationMethod.kuwait => 'الكويت',
    CalculationMethod.qatar => 'قطر',
    CalculationMethod.karachi => 'جامعة العلوم الإسلامية، كراتشي',
    CalculationMethod.jafari => 'جعفري (16 / 4 / 14)',
    CalculationMethod.tehran => 'معهد الجيوفيزياء، طهران',
  };

  static String themeMode(AppThemeMode mode) => switch (mode) {
    AppThemeMode.system => 'حسب الجهاز',
    AppThemeMode.night => 'ليلي',
    AppThemeMode.dawn => 'نهاري',
  };

  static const List<String> _weekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];

  static String weekday(DateTime date) => _weekdays[date.weekday - 1];

  static String month(DateTime date) => '${_months[date.month - 1]} ${date.year}';

  static String shortDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]}';

  static String daysLeft(int days) => switch (days) {
    1 => 'يوم واحد',
    2 => 'يومان',
    <= 10 => '$days أيام',
    _ => '$days يومًا',
  };

  /// For screen readers, where `01:24` would be read as a time of day.
  static String spokenDuration(Duration value) =>
      '${value.inHours} ساعة و${value.inMinutes % 60} دقيقة';
}
