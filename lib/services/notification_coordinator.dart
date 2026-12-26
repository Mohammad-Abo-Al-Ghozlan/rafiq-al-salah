import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import 'notification_planner.dart';

/// Rebuilds the notification plan whenever something it depends on changes.
/// The root widget watches this provider to keep it alive.
final notificationCoordinatorProvider = Provider<NotificationCoordinator>((
  ref,
) {
  final coordinator = NotificationCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  ref.listen(settingsProvider, (_, _) => coordinator.schedule());
  ref.listen(contentProvider, (_, _) => coordinator.schedule());
  ref.listen(myDuasProvider, (_, _) => coordinator.schedule());
  ref.listen(quizAnswersProvider, (_, _) => coordinator.schedule());
  ref.listen(notificationAccessProvider, (_, _) => coordinator.schedule());
  return coordinator;
});

class NotificationCoordinator {
  NotificationCoordinator(this._ref);

  static const Duration _debounce = Duration(milliseconds: 400);

  final Ref _ref;
  Timer? _timer;
  bool _running = false;
  bool _again = false;
  bool _disposed = false;

  /// Coalesces bursts of changes into one re-plan.
  void schedule() {
    _timer?.cancel();
    if (!_disposed) _timer = Timer(_debounce, () => unawaited(_replan()));
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }

  Future<void> _replan() async {
    // Two overlapping runs could cancel each other's notifications.
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _apply();
      } while (_again && !_disposed);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'notification coordinator',
        ),
      );
    } finally {
      _running = false;
    }
  }

  Future<void> _apply() async {
    final settings = _ref.read(settingsProvider);
    if (!settings.onboarded) return;
    final duas = await _ref.read(myDuasProvider.future);
    final answers = await _ref.read(quizAnswersProvider.future);
    if (_disposed) return;
    final schedule = _ref.read(scheduleProvider);
    final content = _ref.read(contentProvider);
    final plan = NotificationPlanner.plan(
      now: _ref.read(clockProvider)().toUtc(),
      schedule: schedule,
      settings: settings,
      duaMoments: {for (final dua in duas) ?dua.moment},
      quizDays: {for (final question in content.quiz) question.day},
      answeredQuizDays: {for (final answer in answers) answer.day},
    );
    await _ref
        .read(notificationGatewayProvider)
        .replaceAll(plan, schedule.location);
  }
}
