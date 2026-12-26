import 'package:timezone/timezone.dart' as tz;

import '../core/dates.dart';
import '../features/after_salah/dhikr_progress_repository.dart';
import '../features/contact/contact_message.dart';
import '../features/contact/contact_outbox.dart';
import '../features/my_duas/my_dua.dart';
import '../features/my_duas/my_duas_repository.dart';
import '../features/prayer_times/domain/prayer.dart';
import '../features/quiz/quiz_repository.dart';
import '../services/notification_planner.dart';
import '../services/notification_service.dart';

// Stand-ins for `flutter run -d chrome`. The product ships on Android and iOS
// only: here data lives in memory and is lost on reload, and nothing is
// scheduled as a notification.

class MemoryQuizRepository implements QuizRepository {
  final Map<(int, int), QuizAnswer> _answers = {};

  @override
  Future<List<QuizAnswer>> answers(int hijriYear) async => [
    for (final MapEntry(key: (year, _), value: answer) in _answers.entries)
      if (year == hijriYear) answer,
  ];

  @override
  Future<void> save(int hijriYear, QuizAnswer answer) async {
    _answers.putIfAbsent((hijriYear, answer.day), () => answer);
  }
}

class MemoryMyDuasRepository implements MyDuasRepository {
  final Map<String, MyDua> _duas = {};

  @override
  Future<List<MyDua>> all() async =>
      _duas.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> save(MyDua dua) async => _duas[dua.id] = dua;

  @override
  Future<void> delete(String id) async => _duas.remove(id);
}

class MemoryDhikrProgressRepository implements DhikrProgressRepository {
  final Map<String, Map<String, int>> _sessions = {};

  String _key(DateTime date, Prayer prayer) => '${dateKey(date)}/${prayer.name}';

  @override
  Future<Map<String, int>> load(DateTime date, Prayer prayer) async => {
    ...?_sessions[_key(date, prayer)],
  };

  @override
  Future<void> save(
    DateTime date,
    Prayer prayer,
    String itemId,
    int count,
  ) async {
    _sessions.putIfAbsent(_key(date, prayer), () => {})[itemId] = count;
  }

  @override
  Future<void> clear(DateTime date, Prayer prayer) async =>
      _sessions.remove(_key(date, prayer));
}

class MemoryContactOutbox implements ContactOutbox {
  final Map<String, ContactMessage> _messages = {};

  @override
  Future<void> put(ContactMessage message) async =>
      _messages[message.id] = message;

  @override
  Future<void> remove(String id) async => _messages.remove(id);

  @override
  Future<List<ContactMessage>> pending() async => _messages.values.toList();
}

class NoNotificationGateway implements NotificationGateway {
  @override
  Stream<AppRoute> get taps => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationAccess> access() async => (enabled: true, exact: true);

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> requestExactAlarms() async {}

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> replaceAll(
    List<PlannedNotification> plan,
    tz.Location location,
  ) async {}
}
