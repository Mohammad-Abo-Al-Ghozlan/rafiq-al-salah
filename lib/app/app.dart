import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/after_salah/after_salah_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/quiz/quiz_screen.dart';
import '../features/settings/app_settings.dart';
import '../services/notification_coordinator.dart';
import '../services/notification_planner.dart';
import 'config.dart';
import 'providers.dart';
import 'shell.dart';
import 'theme.dart';

class RamadanApp extends ConsumerStatefulWidget {
  const RamadanApp({super.key});

  @override
  ConsumerState<RamadanApp> createState() => _RamadanAppState();
}

class _RamadanAppState extends ConsumerState<RamadanApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<AppRoute>? _taps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _taps = ref.read(notificationGatewayProvider).taps.listen(_open);
      ref.read(notificationCoordinatorProvider).schedule();
      _refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_taps?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    ref.read(nowProvider.notifier).refresh();
    // Its listener also rebuilds the notification plan.
    ref.invalidate(notificationAccessProvider);
    unawaited(ref.read(contentProvider.notifier).sync());
    unawaited(ref.read(contactServiceProvider).flush());
    unawaited(_refreshPlace());
  }

  Future<void> _refreshPlace() async {
    final before = ref.read(settingsProvider).place;
    final place = await ref.read(locationServiceProvider).refresh(before);
    if (place == null || !mounted) return;
    // Do not overwrite a city the user picked in the meantime.
    if (ref.read(settingsProvider).place != before) return;
    await ref
        .read(settingsProvider.notifier)
        .change((settings) => settings.copyWith(place: place));
  }

  void _open(AppRoute route) {
    final navigator = _navigator.currentState;
    if (navigator == null || !ref.read(settingsProvider).onboarded) return;
    navigator.popUntil((route) => route.isFirst);
    final tabs = ref.read(shellTabProvider.notifier);
    switch (route) {
      case AppRoute.home:
        tabs.select(ShellTab.home);
      case AppRoute.myDuas:
        tabs.select(ShellTab.myDuas);
      case AppRoute.afterSalah:
        navigator.push(AfterSalahScreen.route());
      case AppRoute.quiz:
        navigator.push(QuizScreen.route());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationCoordinatorProvider);
    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      theme: AppTheme.dawn,
      darkTheme: AppTheme.night,
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.night => ThemeMode.dark,
        AppThemeMode.dawn => ThemeMode.light,
      },
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // The design is for phones, so a wide browser window shows a phone-sized
      // column instead of stretching it.
      builder: (context, child) => kIsWeb
          ? ColoredBox(
              color: context.colors.raised,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: child,
                ),
              ),
            )
          : child!,
      home: const _Root(),
    );
  }
}

class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.watch(settingsProvider.select((s) => s.onboarded));
    return onboarded ? const Shell() : const OnboardingScreen();
  }
}
