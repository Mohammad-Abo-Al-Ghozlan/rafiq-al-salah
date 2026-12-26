import 'dart:convert';

import '../../../core/ramadan_calendar.dart';
import 'content_models.dart';

enum ContentBundle { adhkar, quiz }

typedef ParsedBundle<T> = ({int version, List<T> items});

class BundleReference {
  const BundleReference({
    required this.version,
    required this.url,
    required this.sha256,
  });

  final int version;
  final String url;
  final String sha256;
}

class ContentManifest {
  const ContentManifest({required this.ramadan, required this.bundles});

  static const int supportedSchema = 1;

  final RamadanCalendar ramadan;
  final Map<ContentBundle, BundleReference> bundles;
}

/// Parses and validates published content. Every method throws
/// [FormatException] with a readable message when the input is not usable.
///
/// This file must not import Flutter: `tool/check_content.dart` runs it in CI.
abstract final class ContentParser {
  static ParsedBundle<DhikrItem> adhkar(
    String source, {
    required bool requireReview,
  }) => _bundle<DhikrItem>(
    source,
    DhikrItem.fromJson,
    id: (item) => item.id,
    review: requireReview ? (item) => item.review : null,
  );

  static ParsedBundle<QuizQuestion> quiz(
    String source, {
    required bool requireReview,
  }) {
    final bundle = _bundle<QuizQuestion>(
      source,
      QuizQuestion.fromJson,
      id: (item) => item.id,
      review: requireReview ? (item) => item.review : null,
    );
    final days = {for (final question in bundle.items) question.day};
    if (days.length != bundle.items.length) {
      throw const FormatException('Two quiz questions share the same day');
    }
    return bundle;
  }

  static ContentManifest manifest(String source) {
    final json = _object(source);
    if (json['schema'] != ContentManifest.supportedSchema) {
      throw const FormatException('Unsupported manifest schema');
    }
    final ramadan = json['ramadan'];
    if (ramadan is! Map<String, dynamic>) {
      throw const FormatException('Manifest has no ramadan block');
    }
    final bundles = <ContentBundle, BundleReference>{};
    final rawBundles = json['bundles'];
    if (rawBundles is Map<String, dynamic>) {
      for (final bundle in ContentBundle.values) {
        final entry = rawBundles[bundle.name];
        if (entry is! Map<String, dynamic>) continue;
        final version = entry['version'];
        final url = entry['url'];
        final hash = entry['sha256'];
        if (version is! int ||
            url is! String ||
            hash is! String ||
            !RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
          throw FormatException('Invalid manifest entry: ${bundle.name}');
        }
        bundles[bundle] = BundleReference(
          version: version,
          url: url,
          sha256: hash,
        );
      }
    }
    return ContentManifest(
      ramadan: RamadanCalendar.fromJson(ramadan),
      bundles: bundles,
    );
  }

  static ParsedBundle<T> _bundle<T>(
    String source,
    T Function(Map<String, dynamic>) parse, {
    required String Function(T) id,
    required Review? Function(T)? review,
  }) {
    final json = _object(source);
    final version = json['version'];
    final rawItems = json['items'];
    if (version is! int || version < 1 || rawItems is! List) {
      throw const FormatException('Bundle needs "version" and "items"');
    }
    if (rawItems.isEmpty) throw const FormatException('Bundle is empty');
    final ids = <String>{};
    final items = <T>[];
    for (final raw in rawItems) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Bundle items must be objects');
      }
      final item = parse(raw);
      if (!ids.add(id(item))) {
        throw FormatException('Duplicate id: ${id(item)}');
      }
      if (review != null && review(item) == null) {
        throw FormatException('${id(item)}: not approved by a reviewer');
      }
      items.add(item);
    }
    return (version: version, items: List.unmodifiable(items));
  }

  static Map<String, dynamic> _object(String source) {
    final json = jsonDecode(source);
    if (json is Map<String, dynamic>) return json;
    throw const FormatException('Expected a JSON object');
  }
}
