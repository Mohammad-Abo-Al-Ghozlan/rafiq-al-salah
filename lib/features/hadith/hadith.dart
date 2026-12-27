import 'dart:convert';

/// A hadith with its explanation, as published by HadeethEnc.com.
///
/// This file must not import Flutter: `tool/check_content.dart` runs it in CI.
class Hadith {
  const Hadith({
    required this.id,
    required this.text,
    required this.explanation,
    required this.benefits,
    required this.grade,
    required this.takhrij,
    required this.link,
  });

  static const String source = 'Source: HadeethEnc.com';

  final String id;
  final String text;
  final String explanation;
  final String benefits;
  final String grade;
  final String takhrij;
  final String link;
}

/// Throws [FormatException] when the file is not usable. Text is returned
/// exactly as stored: never trim or normalise it.
Map<String, Hadith> parseHadiths(String content) {
  final json = jsonDecode(content);
  final items = json is Map<String, dynamic> ? json['items'] : null;
  if (items is! List) throw const FormatException('Hadiths need "items"');

  final hadiths = <String, Hadith>{};
  for (final raw in items) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('A hadith must be an object');
    }
    String field(String key) {
      final Object? value = raw[key];
      if (value is String && value.trim().isNotEmpty) return value;
      throw FormatException('Hadith ${raw['id']}: "$key" is missing');
    }

    final hadith = Hadith(
      id: field('id'),
      text: field('text'),
      explanation: field('explanation'),
      benefits: field('benefits'),
      grade: field('grade'),
      takhrij: field('takhrij'),
      link: field('link'),
    );
    if (hadiths.containsKey(hadith.id)) {
      throw FormatException('Duplicate hadith: ${hadith.id}');
    }
    hadiths[hadith.id] = hadith;
  }
  return hadiths;
}
