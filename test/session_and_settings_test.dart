import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ramadan_app/features/after_salah/dhikr_session.dart';
import 'package:ramadan_app/features/content/domain/content_models.dart';
import 'package:ramadan_app/features/prayer_times/domain/calculation_method.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer.dart';
import 'package:ramadan_app/features/quiz/quiz_repository.dart';
import 'package:ramadan_app/features/settings/app_settings.dart';

DhikrItem _item(String id, int repeat) => DhikrItem(
  id: id,
  category: DhikrCategory.afterSalah,
  prayers: const {Prayer.fajr},
  traditions: const {Tradition.sunni},
  title: id,
  text: id,
  repeat: repeat,
  source: 'source',
  review: null,
);

void main() {
  group('DhikrSession', () {
    final items = [_item('a', 2), _item('b', 1)];

    test('advances, completes, and ignores extra taps', () {
      var session = DhikrSession.resume(items, const {});
      session = session.tap();
      expect((session.index, session.count), (0, 1));
      session = session.tap();
      expect((session.index, session.count), (1, 0));
      session = session.tap();
      expect(session.isComplete, isTrue);
      expect(identical(session.tap(), session), isTrue);
    });

    test('undo steps back across items and stops at the start', () {
      var session = DhikrSession.resume(items, const {'a': 2, 'b': 1});
      expect(session.isComplete, isTrue);
      session = session.undo();
      expect((session.index, session.count), (1, 0));
      session = session.undo();
      expect((session.index, session.count), (0, 1));
      session = session.undo();
      expect(session.canUndo, isFalse);
    });

    test('resume clamps counts from older content', () {
      final session = DhikrSession.resume(items, const {'a': 99});
      expect((session.index, session.counts.first), (1, 2));
    });
  });

  test('quiz streak', () {
    expect(quizStreak(const [], 5), 0);
    expect(quizStreak(const [1, 2, 3], null), 0);
    expect(quizStreak(const [3, 4, 5], 5), 3);
    // Not answered yet today: the streak is still alive.
    expect(quizStreak(const [3, 4], 5), 2);
    expect(quizStreak(const [1, 2, 4], 5), 1);
    expect(quizStreak(const [1, 2], 5), 0);
  });

  group('AppSettings', () {
    test('survives a JSON round trip', () {
      const settings = AppSettings(
        onboarded: true,
        method: CalculationMethod.jafari,
        tradition: Tradition.jafari,
        adjustments: {Prayer.fajr: -2},
        prayerAlerts: {Prayer.maghrib},
        duaTextSize: 32,
        ramadanOffset: 1,
      );
      final json =
          jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>;
      expect(AppSettings.fromJson(json).toJson(), settings.toJson());
    });

    test('replaces damaged values one by one', () {
      final settings = AppSettings.fromJson(const {
        'onboarded': true,
        'method': 'unknown',
        'place': 5,
        'duaTextSize': 900,
        'adjustments': {'fajr': 500, 'nope': 1},
      });
      expect(settings.onboarded, isTrue);
      expect(settings.method, CalculationMethod.egyptian);
      expect(settings.duaTextSize, AppSettings.maxDuaSize);
      expect(settings.adjustments, {Prayer.fajr: AppSettings.maxAdjustment});
    });
  });
}
