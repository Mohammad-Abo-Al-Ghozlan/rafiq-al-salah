import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../app/strings.dart';
import 'notification_planner.dart';

typedef NotificationAccess = ({bool enabled, bool exact});

abstract interface class NotificationGateway {
  /// Routes of tapped notifications, including the one that opened the app.
  Stream<AppRoute> get taps;

  Future<void> initialize();
  Future<NotificationAccess> access();
  Future<bool> requestPermission();
  Future<void> requestExactAlarms();
  Future<void> openSettings();
  Future<void> replaceAll(List<PlannedNotification> plan, tz.Location location);
}

class LocalNotificationGateway implements NotificationGateway {
  static const NotificationDetails _details = NotificationDetails(
    // A channel's sound and importance cannot change after it is created.
    // To change them, publish a new channel id.
    android: AndroidNotificationDetails(
      'reminders.v1',
      S.channelName,
      channelDescription: S.channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Buffers events until the first listener attaches.
  final StreamController<AppRoute> _taps = StreamController<AppRoute>();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Stream<AppRoute> get taps => _taps.stream;

  @override
  Future<void> initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // Permission is requested later, after the app explains why.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _open(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _open(launch?.notificationResponse?.payload);
    }
  }

  void _open(String? payload) {
    final route = AppRoute.tryParse(payload);
    if (route != null) _taps.add(route);
  }

  @override
  Future<NotificationAccess> access() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final options = await _ios?.checkPermissions();
      return (enabled: options?.isEnabled ?? false, exact: true);
    }
    return (
      enabled: await _android?.areNotificationsEnabled() ?? false,
      exact: await _android?.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> requestExactAlarms() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> openSettings() async {
    await _plugin.openAppNotificationSettings();
  }

  @override
  Future<void> replaceAll(
    List<PlannedNotification> plan,
    tz.Location location,
  ) async {
    await _plugin.cancelAllPendingNotifications();
    final status = await access();
    if (!status.enabled) return;
    final mode = status.exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final item in plan) {
      try {
        await _plugin.zonedSchedule(
          id: item.id,
          scheduledDate: tz.TZDateTime.from(item.time, location),
          notificationDetails: _details,
          androidScheduleMode: mode,
          title: item.title,
          body: item.body,
          payload: item.route.name,
        );
      } on ArgumentError catch (error) {
        // The time passed while the loop was running.
        debugPrint('Skipped notification ${item.id}: $error');
      } on PlatformException catch (error) {
        debugPrint('Could not schedule ${item.id}: $error');
      }
    }
  }
}
