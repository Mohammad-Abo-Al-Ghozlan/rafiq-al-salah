import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ramadan_app/features/content/domain/content_models.dart';
import 'package:ramadan_app/core/ramadan_calendar.dart';
import 'package:ramadan_app/features/content/data/content_repository.dart';
import 'package:ramadan_app/features/content/data/content_sync.dart';
import 'package:ramadan_app/features/content/domain/content_parser.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _seed(String name) => File('assets/seed/$name').readAsStringSync();

Map<String, Object?> _item(String id, {bool reviewed = true}) => {
  'id': id,
  'category': 'after_salah',
  'prayers': ['fajr'],
  'traditions': ['sunni'],
  'titleAr': 'عنوان',
  'textAr': 'نص',
  'repeat': 3,
  'source': 'مصدر',
  'review': reviewed ? {'by': 'reviewer', 'on': '2027-01-01'} : null,
};

String _bundle(int version, List<Map<String, Object?>> items) =>
    jsonEncode({'version': version, 'items': items});

void main() {
  group('source link', () {
    DhikrItem parse(String source, String? url) => DhikrItem.fromJson({
      'id': 'x',
      'category': 'general',
      'prayers': <String>[],
      'traditions': ['sunni'],
      'titleAr': 't',
      'textAr': 't',
      'repeat': 1,
      'source': source,
      'sourceUrl': ?url,
    });

    test('is kept when it is an https link', () {
      const url = 'https://islamhouse.com/ar/books/2842277/';
      expect(parse('Source: IslamHouse.com', url).sourceUrl, url);
    });

    test('is required for IslamHouse', () {
      expect(
        () => parse('Source: IslamHouse.com', null),
        throwsFormatException,
      );
    });

    test('must use https', () {
      expect(() => parse('s', 'http://example.com'), throwsFormatException);
    });
  });

  group('bundled content', () {
    test('adhkar are valid and every prayer has some', () {
      final bundle = ContentParser.adhkar(
        _seed('adhkar.json'),
        requireReview: false,
      );
      for (final prayer in Prayer.obligatory) {
        expect(
          bundle.items.where((item) => item.prayers.contains(prayer)),
          isNotEmpty,
        );
      }
    });

    test('quiz has one question for each of the 30 days', () {
      final bundle = ContentParser.quiz(
        _seed('quiz.json'),
        requireReview: false,
      );
      expect(bundle.items.map((question) => question.day).toSet(), {
        for (var day = 1; day <= 30; day++) day,
      });
    });

    test('manifest is valid', () {
      expect(
        ContentParser.manifest(_seed('manifest.json')).ramadan.hijriYear,
        1448,
      );
    });
  });

  group('parser', () {
    test('refuses text without a reviewer when review is required', () {
      final source = _bundle(1, [_item('a', reviewed: false)]);
      expect(
        () => ContentParser.adhkar(source, requireReview: true),
        throwsFormatException,
      );
      expect(
        ContentParser.adhkar(source, requireReview: false).items,
        hasLength(1),
      );
    });

    test('refuses duplicates and missing sources', () {
      expect(
        () => ContentParser.adhkar(
          _bundle(1, [_item('a'), _item('a')]),
          requireReview: true,
        ),
        throwsFormatException,
      );
      expect(
        () => ContentParser.adhkar(
          _bundle(1, [_item('a')..['source'] = ' ']),
          requireReview: true,
        ),
        throwsFormatException,
      );
    });
  });

  group('sync', () {
    late _FakeRepository repository;
    late _FakePreferences preferences;

    setUp(() {
      repository = _FakeRepository();
      preferences = _FakePreferences();
    });

    ContentSync sync(String payload, {String? hash}) {
      final manifest = jsonEncode({
        'schema': 1,
        'ramadan': {
          'hijriYear': 1448,
          'startDate': '2027-02-09',
          'confirmed': true,
        },
        'bundles': {
          'adhkar': {
            'version': 2,
            'url': '/content/adhkar.v2.json',
            'sha256': hash ?? sha256.convert(utf8.encode(payload)).toString(),
          },
        },
      });
      return ContentSync(
        baseUri: Uri.parse('https://api.example.com'),
        client: MockClient(
          (request) async => http.Response.bytes(
            utf8.encode(
              request.url.path.endsWith('manifest.json') ? manifest : payload,
            ),
            200,
          ),
        ),
        repository: repository,
        now: () => DateTime.utc(2027, 2, 1),
        preferences: preferences,
      );
    }

    test('stores a newer, valid bundle', () async {
      final payload = _bundle(2, [_item('a')]);
      expect(await sync(payload).run(), isTrue);
      expect(repository.saved[ContentBundle.adhkar]?.payload, payload);
      expect(repository.ramadan?.confirmed, isTrue);
    });

    test('keeps the old content on a hash mismatch', () async {
      final result = await sync(
        _bundle(2, [_item('a')]),
        hash: '0' * 64,
      ).run();
      expect(result, isFalse);
      expect(repository.saved, isEmpty);
      expect(repository.ramadan, isNull);
      expect(preferences.values, isEmpty);
    });

    test('keeps the old content when an item is not reviewed', () async {
      final payload = _bundle(2, [_item('a', reviewed: false)]);
      expect(await sync(payload).run(), isFalse);
      expect(repository.saved, isEmpty);
    });

    test('does not check again within six hours', () async {
      final payload = _bundle(2, [_item('a')]);
      expect(await sync(payload).run(), isTrue);
      expect(await sync(payload).run(), isFalse);
    });
  });
}

class _FakeRepository extends Fake implements ContentRepository {
  Map<ContentBundle, ({int version, String payload})> saved = {};
  RamadanCalendar? ramadan;

  @override
  Future<Map<ContentBundle, int>> versions() async => {
    ContentBundle.adhkar: 1,
    ContentBundle.quiz: 1,
  };

  @override
  Future<void> save({
    required Map<ContentBundle, ({int version, String payload})> bundles,
    required RamadanCalendar ramadan,
  }) async {
    saved = bundles;
    this.ramadan = ramadan;
  }
}

class _FakePreferences extends Fake implements SharedPreferencesAsync {
  final Map<String, int> values = {};

  @override
  Future<int?> getInt(String key) async => values[key];

  @override
  Future<void> setInt(String key, int value) async => values[key] = value;
}
