import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/ramadan_calendar.dart';
import '../domain/content_models.dart';
import '../domain/content_parser.dart';

/// Reads content from the database, falling back to the copy inside the app.
class ContentRepository {
  ContentRepository(this._db, this._assets);

  static const String _ramadanKey = 'ramadan';

  /// Null in the browser preview, which only shows the bundled content.
  final Database? _db;
  final AssetBundle _assets;

  Future<AppContent> load() async {
    final adhkarSeed = ContentParser.adhkar(
      await _seed('adhkar.json'),
      requireReview: false,
    );
    final quizSeed = ContentParser.quiz(
      await _seed('quiz.json'),
      requireReview: false,
    );
    final manifestSeed = ContentParser.manifest(await _seed('manifest.json'));

    final adhkar = _newest(
      adhkarSeed,
      await _stored(ContentBundle.adhkar.name),
      (payload) => ContentParser.adhkar(payload, requireReview: true),
    );
    final quiz = _newest(
      quizSeed,
      await _stored(ContentBundle.quiz.name),
      (payload) => ContentParser.quiz(payload, requireReview: true),
    );
    return AppContent(
      adhkar: adhkar.items,
      quiz: quiz.items,
      ramadan: _ramadan(manifestSeed.ramadan, await _stored(_ramadanKey)),
    );
  }

  /// The version in use, so that sync only downloads something newer.
  Future<Map<ContentBundle, int>> versions() async {
    final adhkarSeed = ContentParser.adhkar(
      await _seed('adhkar.json'),
      requireReview: false,
    ).version;
    final quizSeed = ContentParser.quiz(
      await _seed('quiz.json'),
      requireReview: false,
    ).version;
    final rows = await _db?.query('content_bundles') ?? const [];
    final stored = {
      for (final row in rows) row['name']! as String: row['version']! as int,
    };
    int newest(ContentBundle bundle, int seed) {
      final version = stored[bundle.name] ?? 0;
      return version > seed ? version : seed;
    }

    return {
      ContentBundle.adhkar: newest(ContentBundle.adhkar, adhkarSeed),
      ContentBundle.quiz: newest(ContentBundle.quiz, quizSeed),
    };
  }

  /// Stores validated updates together, so a failure keeps the old content.
  Future<void> save({
    required Map<ContentBundle, ({int version, String payload})> bundles,
    required RamadanCalendar ramadan,
  }) async => _db?.transaction((txn) async {
    for (final MapEntry(key: bundle, value: update) in bundles.entries) {
      await txn.insert('content_bundles', {
        'name': bundle.name,
        'version': update.version,
        'payload': update.payload,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await txn.insert('content_bundles', {
      'name': _ramadanKey,
      'version': ramadan.hijriYear,
      'payload': jsonEncode(ramadan.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  Future<String> _seed(String file) => _assets.loadString('assets/seed/$file');

  Future<String?> _stored(String name) async {
    final rows =
        await _db?.query(
          'content_bundles',
          columns: ['payload'],
          where: 'name = ?',
          whereArgs: [name],
        ) ??
        const [];
    return rows.isEmpty ? null : rows.first['payload'] as String?;
  }

  ParsedBundle<T> _newest<T>(
    ParsedBundle<T> seed,
    String? stored,
    ParsedBundle<T> Function(String) parse,
  ) {
    if (stored == null) return seed;
    try {
      final parsed = parse(stored);
      return parsed.version > seed.version ? parsed : seed;
    } on FormatException {
      return seed;
    }
  }

  RamadanCalendar _ramadan(RamadanCalendar seed, String? stored) {
    if (stored == null) return seed;
    try {
      final json = jsonDecode(stored);
      if (json is! Map<String, dynamic>) return seed;
      final parsed = RamadanCalendar.fromJson(json);
      // A newer app release may already carry next year's date.
      return parsed.hijriYear >= seed.hijriYear ? parsed : seed;
    } on FormatException {
      return seed;
    }
  }
}
