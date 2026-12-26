import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../after_salah/dhikr_session.dart';
import '../prayer_times/domain/prayer.dart';

/// Bumped after a dhikr count is written, so the lantern reads it again.
final dhikrRevisionProvider = NotifierProvider<DhikrRevision, int>(
  DhikrRevision.new,
);

class DhikrRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// The day the lantern shows. Before Fajr it is still yesterday's, the same
/// day the after-salah counter saves the Isha adhkar under.
final lanternDateProvider = Provider<DateTime>((ref) {
  final now = ref.watch(nowProvider);
  final schedule = ref.watch(scheduleProvider);
  return schedule.current(now)?.date ?? schedule.dateOf(now);
});

/// The prayers whose after-salah adhkar are finished on the lantern's day.
final litPrayersProvider = FutureProvider<Set<Prayer>>((ref) async {
  ref.watch(dhikrRevisionProvider);
  final date = ref.watch(lanternDateProvider);
  final content = ref.watch(contentProvider);
  final tradition = ref.watch(settingsProvider.select((s) => s.tradition));
  final repository = ref.watch(dhikrProgressRepositoryProvider);

  final lit = <Prayer>{};
  for (final prayer in Prayer.obligatory) {
    final items = content.afterSalah(prayer, tradition);
    if (items.isEmpty) continue;
    final saved = await repository.load(date, prayer);
    if (DhikrSession.resume(items, saved).isComplete) lit.add(prayer);
  }
  return lit;
});
