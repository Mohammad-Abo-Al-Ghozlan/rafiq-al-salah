import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;

import '../core/app_database.dart';
import '../features/after_salah/dhikr_progress_repository.dart';
import '../features/contact/contact_outbox.dart';
import '../features/content/data/content_repository.dart';
import '../features/content/domain/content_models.dart';
import '../features/my_duas/my_duas_repository.dart';
import '../features/quiz/quiz_repository.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/settings_store.dart';
import '../services/notification_service.dart';
import 'app.dart';
import 'browser_preview.dart';
import 'providers.dart';
import 'strings.dart';
import 'theme.dart';

/// Everything that must exist before the first screen.
class AppDependencies {
  const AppDependencies({
    required this.settings,
    required this.settingsStore,
    required this.content,
    required this.contentRepository,
    required this.quizRepository,
    required this.myDuasRepository,
    required this.progressRepository,
    required this.contactOutbox,
    required this.notifications,
    required this.appVersion,
  });

  static Future<AppDependencies> create() async {
    tz_data.initializeTimeZones();
    if (kIsWeb) return _forBrowser();
    final db = await AppDatabase.open();
    final settingsStore = SettingsStore();
    final contentRepository = ContentRepository(db, rootBundle);
    final notifications = LocalNotificationGateway();
    try {
      await notifications.initialize();
    } on PlatformException catch (error) {
      // The app is still useful without notifications.
      debugPrint('Notifications are unavailable: $error');
    }
    return AppDependencies(
      settings: await settingsStore.load(),
      settingsStore: settingsStore,
      content: await contentRepository.load(),
      contentRepository: contentRepository,
      quizRepository: SqliteQuizRepository(db),
      myDuasRepository: SqliteMyDuasRepository(db),
      progressRepository: SqliteDhikrProgressRepository(db),
      contactOutbox: SqliteContactOutbox(db),
      notifications: notifications,
      appVersion: (await PackageInfo.fromPlatform()).version,
    );
  }

  static Future<AppDependencies> _forBrowser() async {
    final settingsStore = SettingsStore();
    final contentRepository = ContentRepository(null, rootBundle);
    return AppDependencies(
      settings: await settingsStore.load(),
      settingsStore: settingsStore,
      content: await contentRepository.load(),
      contentRepository: contentRepository,
      quizRepository: MemoryQuizRepository(),
      myDuasRepository: MemoryMyDuasRepository(),
      progressRepository: MemoryDhikrProgressRepository(),
      contactOutbox: MemoryContactOutbox(),
      notifications: NoNotificationGateway(),
      appVersion: 'preview',
    );
  }

  final AppSettings settings;
  final SettingsStore settingsStore;
  final AppContent content;
  final ContentRepository contentRepository;
  final QuizRepository quizRepository;
  final MyDuasRepository myDuasRepository;
  final DhikrProgressRepository progressRepository;
  final ContactOutbox contactOutbox;
  final NotificationGateway notifications;
  final String appVersion;
}

/// Prepares the dependencies, and offers a retry if that fails.
class BootstrapGate extends StatefulWidget {
  const BootstrapGate({super.key});

  @override
  State<BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<BootstrapGate> {
  AppDependencies? _dependencies;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      final dependencies = await AppDependencies.create();
      if (mounted) setState(() => _dependencies = dependencies);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'startup'),
      );
      if (mounted) setState(() => _failed = true);
    }
  }

  void _retry() {
    setState(() => _failed = false);
    unawaited(_start());
  }

  @override
  Widget build(BuildContext context) {
    final d = _dependencies;
    if (d != null) {
      return ProviderScope(
        // Failures are shown with a retry button instead of being repeated.
        retry: (_, _) => null,
        overrides: [
          initialSettingsProvider.overrideWithValue(d.settings),
          settingsStoreProvider.overrideWithValue(d.settingsStore),
          initialContentProvider.overrideWithValue(d.content),
          contentRepositoryProvider.overrideWithValue(d.contentRepository),
          quizRepositoryProvider.overrideWithValue(d.quizRepository),
          myDuasRepositoryProvider.overrideWithValue(d.myDuasRepository),
          dhikrProgressRepositoryProvider.overrideWithValue(
            d.progressRepository,
          ),
          contactOutboxProvider.overrideWithValue(d.contactOutbox),
          notificationGatewayProvider.overrideWithValue(d.notifications),
          appVersionProvider.overrideWithValue(d.appVersion),
        ],
        child: const RamadanApp(),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.night,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: _failed
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(S.loadError),
                      TextButton(
                        onPressed: _retry,
                        child: const Text(S.retry),
                      ),
                    ],
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
