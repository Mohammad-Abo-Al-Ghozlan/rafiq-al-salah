import '../../../core/ramadan_calendar.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../settings/app_settings.dart';

enum DhikrCategory {
  afterSalah('after_salah'),
  ramadan('ramadan'),
  quran('quran'),
  general('general');

  const DhikrCategory(this.code);
  final String code;

  static DhikrCategory? tryParse(Object? value) {
    for (final category in values) {
      if (category.code == value) return category;
    }
    return null;
  }
}

/// Who approved a religious text, and when.
class Review {
  const Review({required this.by, required this.on});

  static Review? tryParse(Object? json) {
    if (json is! Map) return null;
    final by = json['by'];
    final on = json['on'];
    if (by is! String || by.trim().isEmpty || on is! String || on.isEmpty) {
      return null;
    }
    return Review(by: by, on: on);
  }

  final String by;
  final String on;
}

class DhikrItem {
  const DhikrItem({
    required this.id,
    required this.category,
    required this.prayers,
    required this.traditions,
    required this.title,
    required this.text,
    required this.repeat,
    required this.source,
    required this.review,
    this.sourceUrl,
    this.hadithId,
  });

  factory DhikrItem.fromJson(Map<String, dynamic> json) {
    final id = _string(json, 'id');
    final category = DhikrCategory.tryParse(json['category']);
    if (category == null) throw FormatException('$id: unknown category');
    final prayers = _list(json, 'prayers')
        .map((value) => Prayer.tryParse(value) ?? _fail('$id: bad prayer'))
        .toSet();
    final traditions = _list(json, 'traditions')
        .map((value) => Tradition.tryParse(value) ?? _fail('$id: bad tradition'))
        .toSet();
    if (traditions.isEmpty) throw FormatException('$id: no tradition');
    if (category == DhikrCategory.afterSalah && prayers.isEmpty) {
      throw FormatException('$id: after-salah items need prayers');
    }
    final repeat = json['repeat'];
    if (repeat is! int || repeat < 1 || repeat > 1000) {
      throw FormatException('$id: repeat must be 1 to 1000');
    }
    final source = _string(json, 'source');
    final sourceUrl = _httpsLink(json, 'sourceUrl');
    // IslamHouse allows use of a book only with the link of its page.
    if (source.contains('IslamHouse.com') && sourceUrl == null) {
      throw FormatException('$id: an IslamHouse source needs "sourceUrl"');
    }
    final Object? hadithId = json['hadithId'];
    if (hadithId != null && hadithId is! String) {
      throw FormatException('$id: "hadithId" must be a string');
    }
    return DhikrItem(
      id: id,
      category: category,
      prayers: prayers,
      traditions: traditions,
      title: _string(json, 'titleAr'),
      text: _string(json, 'textAr'),
      repeat: repeat,
      source: source,
      sourceUrl: sourceUrl,
      hadithId: hadithId as String?,
      review: Review.tryParse(json['review']),
    );
  }

  final String id;
  final DhikrCategory category;
  final Set<Prayer> prayers;
  final Set<Tradition> traditions;
  final String title;
  final String text;
  final int repeat;
  final String source;

  /// The page the text was taken from, when its publisher asks for a link.
  final String? sourceUrl;

  /// The HadeethEnc hadith that mentions this text, if one is bundled.
  final String? hadithId;
  final Review? review;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.day,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.source,
    required this.review,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final id = _string(json, 'id');
    final day = json['day'];
    final answer = json['answerIndex'];
    final options = [
      for (final option in _list(json, 'options'))
        if (option is String && option.trim().isNotEmpty)
          option
        else
          _fail('$id: empty option'),
    ];
    if (day is! int || day < 1 || day > 30) {
      throw FormatException('$id: day must be 1 to 30');
    }
    if (options.length < 2 || options.toSet().length != options.length) {
      throw FormatException('$id: options must be at least 2 and distinct');
    }
    if (answer is! int || answer < 0 || answer >= options.length) {
      throw FormatException('$id: answerIndex is out of range');
    }
    return QuizQuestion(
      id: id,
      day: day,
      question: _string(json, 'question'),
      options: options,
      answerIndex: answer,
      explanation: _string(json, 'explanation'),
      source: _string(json, 'source'),
      review: Review.tryParse(json['review']),
    );
  }

  final String id;
  final int day;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final String source;
  final Review? review;
}

/// Everything the app shows that can change without a store release.
class AppContent {
  const AppContent({
    required this.adhkar,
    required this.quiz,
    required this.ramadan,
  });

  final List<DhikrItem> adhkar;
  final List<QuizQuestion> quiz;
  final RamadanCalendar ramadan;

  QuizQuestion? questionFor(int? day) {
    for (final question in quiz) {
      if (question.day == day) return question;
    }
    return null;
  }

  List<DhikrItem> afterSalah(Prayer prayer, Tradition tradition) => [
    for (final item in adhkar)
      if (item.category == DhikrCategory.afterSalah &&
          item.prayers.contains(prayer) &&
          item.traditions.contains(tradition))
        item,
  ];

  List<DhikrItem> inCategory(DhikrCategory category, Tradition tradition) => [
    for (final item in adhkar)
      if (item.category == category && item.traditions.contains(tradition))
        item,
  ];
}

Never _fail(String message) => throw FormatException(message);

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('${json['id']}: "$key" is missing');
}

String? _httpsLink(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) {
    final uri = Uri.tryParse(value);
    if (uri != null && uri.isScheme('https') && uri.host.isNotEmpty) {
      return value;
    }
  }
  throw FormatException('${json['id']}: "$key" must be an https link');
}

List<Object?> _list(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is List) return value.cast<Object?>();
  throw FormatException('${json['id']}: "$key" must be a list');
}
