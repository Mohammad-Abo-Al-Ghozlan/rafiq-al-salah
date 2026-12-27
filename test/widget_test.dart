import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ramadan_app/app/app.dart';
import 'package:ramadan_app/app/providers.dart';
import 'package:ramadan_app/app/strings.dart';
import 'package:ramadan_app/features/after_salah/dhikr_progress_repository.dart';
import 'package:ramadan_app/features/contact/contact_message.dart';
import 'package:ramadan_app/features/contact/contact_outbox.dart';
import 'package:ramadan_app/features/content/domain/content_models.dart';
import 'package:ramadan_app/features/content/domain/content_parser.dart';
import 'package:ramadan_app/features/hadith/hadith.dart';
import 'package:ramadan_app/features/hadith/hadith_providers.dart';
import 'package:ramadan_app/features/hadith/hadith_screen.dart';
import 'package:ramadan_app/features/my_duas/my_dua.dart';
import 'package:ramadan_app/features/my_duas/my_duas_repository.dart';
import 'package:ramadan_app/features/prayer_times/domain/prayer.dart';
import 'package:ramadan_app/features/quiz/quiz_repository.dart';
import 'package:ramadan_app/features/settings/app_settings.dart';
import 'package:ramadan_app/features/settings/settings_store.dart';
import 'package:ramadan_app/services/notification_planner.dart';
import 'package:ramadan_app/services/notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  late _FakeProgress progress;
  late _FakeQuiz quiz;
  setUp(() {
    progress = _FakeProgress();
    quiz = _FakeQuiz();
  });

  Future<void> pumpApp(WidgetTester tester, AppSettings settings) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    String seed(String name) => File('assets/seed/$name').readAsStringSync();
    final content = AppContent(
      adhkar: ContentParser.adhkar(
        seed('adhkar.json'),
        requireReview: false,
      ).items,
      quiz: ContentParser.quiz(seed('quiz.json'), requireReview: false).items,
      ramadan: ContentParser.manifest(seed('manifest.json')).ramadan,
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          initialSettingsProvider.overrideWithValue(settings),
          initialContentProvider.overrideWithValue(content),
          settingsStoreProvider.overrideWithValue(_FakeSettingsStore()),
          quizRepositoryProvider.overrideWithValue(quiz),
          myDuasRepositoryProvider.overrideWithValue(_FakeDuas()),
          dhikrProgressRepositoryProvider.overrideWithValue(progress),
          contactOutboxProvider.overrideWithValue(_FakeOutbox()),
          notificationGatewayProvider.overrideWithValue(_FakeGateway()),
          appVersionProvider.overrideWithValue('1.0.0'),
          hadithsProvider.overrideWith(
            (ref) async => parseHadiths(seed('hadiths.json')),
          ),
          // Ramadan day 5, 14:00 in Beirut: after Dhuhr, before Asr.
          clockProvider.overrideWithValue(() => DateTime.utc(2027, 2, 12, 12)),
        ],
        child: const RamadanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('first run shows onboarding, then the home screen', (
    tester,
  ) async {
    await pumpApp(tester, const AppSettings());
    await tester.scrollUntilVisible(find.text('ابدأ من دون تذكيرات'), 200);
    await tester.tap(find.text('ابدأ من دون تذكيرات'));
    await tester.pumpAndSettle();
    expect(find.text('رمضان 5'), findsOneWidget);
    expect(find.text('متبقٍّ على الإفطار'), findsOneWidget);
  });

  testWidgets('after-salah mode counts and saves', (tester) async {
    await pumpApp(tester, const AppSettings(onboarded: true));
    await tester.tap(find.text(S.afterSalah));
    await tester.pumpAndSettle();
    expect(find.text('بعد صلاة الظهر'), findsWidgets);
    await tester.tap(find.text('من 3'));
    await tester.pumpAndSettle();
    expect(progress.counts['after-salah-istighfar'], 1);
  });

  testWidgets('finishing the adhkar lights the lantern', (tester) async {
    // The fake store ignores the prayer, so one full set lights all panes.
    final content = ContentParser.adhkar(
      File('assets/seed/adhkar.json').readAsStringSync(),
      requireReview: false,
    ).items;
    for (final item in content) {
      if (item.category == DhikrCategory.afterSalah) {
        progress.counts[item.id] = item.repeat;
      }
    }
    progress.counts['after-salah-istighfar'] = 2;
    await pumpApp(tester, const AppSettings(onboarded: true));

    await tester.tap(find.text(S.afterSalah));
    await tester.pumpAndSettle();
    await tester.tap(find.text('من 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.close));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('أضأت 5 من 5'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('أضأت 5 من 5'), findsOneWidget);
  });

  testWidgets('the home screen ends with the signature', (tester) async {
    await pumpApp(tester, const AppSettings(onboarded: true));
    await tester.scrollUntilVisible(
      find.text('© 2027 Mo.Ghoz'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('© 2027 Mo.Ghoz'), findsOneWidget);
  });

  testWidgets('a dua opens its hadith with the source', (tester) async {
    await pumpApp(tester, const AppSettings(onboarded: true));
    await tester.tap(find.text(S.adhkar).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(HadithScreen.title).first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(Hadith.source),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(Hadith.source), findsOneWidget);
  });

  testWidgets('the quiz accepts one answer and explains it', (tester) async {
    await pumpApp(tester, const AppSettings(onboarded: true));
    await tester.scrollUntilVisible(
      find.text(S.quiz),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(S.quiz));
    await tester.pumpAndSettle();
    // Day 5 asks how many verses al-Fatiha has.
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    expect(find.text('صحيح'), findsOneWidget);
    expect(quiz.saved.single.correct, isTrue);
  });
}

class _FakeSettingsStore extends Fake implements SettingsStore {
  @override
  Future<void> save(AppSettings settings) async {}
}

class _FakeQuiz implements QuizRepository {
  final List<QuizAnswer> saved = [];

  @override
  Future<List<QuizAnswer>> answers(int hijriYear) async => [...saved];

  @override
  Future<void> save(int hijriYear, QuizAnswer answer) async =>
      saved.add(answer);
}

class _FakeDuas implements MyDuasRepository {
  @override
  Future<List<MyDua>> all() async => const [];

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> save(MyDua dua) async {}
}

class _FakeProgress implements DhikrProgressRepository {
  final Map<String, int> counts = {};

  @override
  Future<void> clear(DateTime date, Prayer prayer) async => counts.clear();

  @override
  Future<Map<String, int>> load(DateTime date, Prayer prayer) async => {
    ...counts,
  };

  @override
  Future<void> save(
    DateTime date,
    Prayer prayer,
    String itemId,
    int count,
  ) async => counts[itemId] = count;
}

class _FakeOutbox implements ContactOutbox {
  @override
  Future<List<ContactMessage>> pending() async => const [];

  @override
  Future<void> put(ContactMessage message) async {}

  @override
  Future<void> remove(String id) async {}
}

class _FakeGateway implements NotificationGateway {
  @override
  Stream<AppRoute> get taps => const Stream.empty();

  @override
  Future<NotificationAccess> access() async => (enabled: true, exact: true);

  @override
  Future<void> initialize() async {}

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> replaceAll(
    List<PlannedNotification> plan,
    tz.Location location,
  ) async {}

  @override
  Future<void> requestExactAlarms() async {}

  @override
  Future<bool> requestPermission() async => true;
}
