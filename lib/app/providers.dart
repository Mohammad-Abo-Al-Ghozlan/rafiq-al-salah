import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../features/after_salah/dhikr_progress_repository.dart';
import '../features/contact/contact_outbox.dart';
import '../features/contact/contact_service.dart';
import '../features/content/data/content_repository.dart';
import '../features/content/data/content_sync.dart';
import '../features/content/domain/content_models.dart';
import '../features/my_duas/my_dua.dart';
import '../features/my_duas/my_duas_repository.dart';
import '../features/prayer_times/data/location_service.dart';
import '../features/prayer_times/domain/prayer_schedule.dart';
import '../features/quiz/quiz_repository.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/settings_store.dart';
import '../services/notification_service.dart';
import 'config.dart';

/// Objects created before the first frame. `main.dart` and tests supply them.
Provider<T> _required<T>(String name) => Provider<T>(
  (ref) => throw StateError('$name was not provided at startup'),
);

final initialSettingsProvider = _required<AppSettings>('AppSettings');
final initialContentProvider = _required<AppContent>('AppContent');
final contentRepositoryProvider = _required<ContentRepository>(
  'ContentRepository',
);
final quizRepositoryProvider = _required<QuizRepository>('QuizRepository');
final myDuasRepositoryProvider = _required<MyDuasRepository>(
  'MyDuasRepository',
);
final dhikrProgressRepositoryProvider = _required<DhikrProgressRepository>(
  'DhikrProgressRepository',
);
final contactOutboxProvider = _required<ContactOutbox>('ContactOutbox');
final settingsStoreProvider = _required<SettingsStore>('SettingsStore');
final notificationGatewayProvider = _required<NotificationGateway>(
  'NotificationGateway',
);
final appVersionProvider = _required<String>('App version');

final clockProvider = Provider<DateTime Function()>((ref) {
  final preview = AppConfig.previewNow;
  if (preview == null) return DateTime.now;
  final shift = preview.difference(DateTime.now());
  return () => DateTime.now().add(shift);
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final locationServiceProvider = Provider((ref) => LocationService());

/// The current UTC time, updated at the start of every minute.
final nowProvider = NotifierProvider<MinuteTicker, DateTime>(MinuteTicker.new);

class MinuteTicker extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    return _tick();
  }

  /// Call when the app returns to the foreground: timers stop in between.
  void refresh() => state = _tick();

  DateTime _tick() {
    final now = ref.read(clockProvider)().toUtc();
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: 60000 - now.second * 1000 - now.millisecond + 5),
      refresh,
    );
    return now;
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  Future<void> change(AppSettings Function(AppSettings) update) async {
    state = update(state);
    await ref.read(settingsStoreProvider).save(state);
  }
}

final contentProvider = NotifierProvider<ContentController, AppContent>(
  ContentController.new,
);

class ContentController extends Notifier<AppContent> {
  bool _syncing = false;

  @override
  AppContent build() => ref.watch(initialContentProvider);

  Future<void> sync() async {
    final baseUri = AppConfig.apiBaseUri;
    if (_syncing || baseUri == null) return;
    _syncing = true;
    try {
      final repository = ref.read(contentRepositoryProvider);
      final changed = await ContentSync(
        baseUri: baseUri,
        client: ref.read(httpClientProvider),
        repository: repository,
        now: ref.read(clockProvider),
      ).run();
      if (changed) {
        final content = await repository.load();
        if (ref.mounted) state = content;
      }
    } finally {
      _syncing = false;
    }
  }
}

final scheduleProvider = Provider<PrayerSchedule>((ref) {
  final settings = ref.watch(settingsProvider);
  final ramadan = ref.watch(contentProvider.select((c) => c.ramadan));
  return PrayerSchedule(
    place: settings.place,
    method: settings.method,
    hanafiAsr: settings.hanafiAsr,
    adjustments: settings.adjustments,
    ramadan: ramadan.withOffset(settings.ramadanOffset),
  );
});

/// Today's civil date in the chosen place.
final todayProvider = Provider<DateTime>(
  (ref) => ref.watch(scheduleProvider).dateOf(ref.watch(nowProvider)),
);

final ramadanDayProvider = Provider<int?>(
  (ref) => ref.watch(scheduleProvider).ramadan.dayOn(ref.watch(todayProvider)),
);

final quizAnswersProvider =
    AsyncNotifierProvider<QuizAnswersController, List<QuizAnswer>>(
      QuizAnswersController.new,
    );

class QuizAnswersController extends AsyncNotifier<List<QuizAnswer>> {
  int get _year => ref.read(contentProvider).ramadan.hijriYear;

  @override
  Future<List<QuizAnswer>> build() {
    final year = ref.watch(contentProvider.select((c) => c.ramadan.hijriYear));
    return ref.watch(quizRepositoryProvider).answers(year);
  }

  Future<void> answer(QuizQuestion question, int chosen) async {
    final repository = ref.read(quizRepositoryProvider);
    final year = _year;
    await repository.save(
      year,
      QuizAnswer(
        day: question.day,
        questionId: question.id,
        chosen: chosen,
        correct: chosen == question.answerIndex,
      ),
    );
    final answers = await repository.answers(year);
    if (ref.mounted) state = AsyncData(answers);
  }
}

final quizStreakProvider = Provider<int>((ref) {
  final answers = ref.watch(quizAnswersProvider).value ?? const [];
  return quizStreak(
    answers.map((answer) => answer.day),
    ref.watch(ramadanDayProvider),
  );
});

final myDuasProvider = AsyncNotifierProvider<MyDuasController, List<MyDua>>(
  MyDuasController.new,
);

class MyDuasController extends AsyncNotifier<List<MyDua>> {
  @override
  Future<List<MyDua>> build() => ref.watch(myDuasRepositoryProvider).all();

  Future<void> add(String text, DuaMoment? moment) => save(
    MyDua(
      id: const Uuid().v4(),
      text: text.trim(),
      moment: moment,
      createdAt: ref.read(clockProvider)().toUtc(),
    ),
  );

  Future<void> save(MyDua dua) async {
    await ref.read(myDuasRepositoryProvider).save(dua);
    await _reload();
  }

  Future<void> delete(String id) async {
    await ref.read(myDuasRepositoryProvider).delete(id);
    await _reload();
  }

  Future<void> _reload() async {
    final duas = await ref.read(myDuasRepositoryProvider).all();
    if (ref.mounted) state = AsyncData(duas);
  }
}

final contactServiceProvider = Provider<ContactService>(
  (ref) => ContactService(
    baseUri: AppConfig.apiBaseUri,
    client: ref.watch(httpClientProvider),
    outbox: ref.watch(contactOutboxProvider),
    appVersion: ref.watch(appVersionProvider),
    platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
  ),
);

/// Whether the phone allows notifications. Refreshed on every resume.
final notificationAccessProvider = FutureProvider<NotificationAccess>(
  (ref) => ref.watch(notificationGatewayProvider).access(),
);
