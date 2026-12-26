import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../prayer_times/domain/calculation_method.dart';
import '../settings/app_settings.dart';
import '../settings/place_picker.dart';

/// One short page: place, tradition, then the notification permission.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _finishing = false;

  void _selectTradition(Tradition tradition) => unawaited(
    ref
        .read(settingsProvider.notifier)
        .change(
          (settings) => settings.copyWith(
            tradition: tradition,
            method: switch (tradition) {
              Tradition.sunni => CalculationMethod.egyptian,
              Tradition.jafari => CalculationMethod.jafari,
            },
          ),
        ),
  );

  Future<void> _finish({required bool withReminders}) async {
    if (_finishing) return;
    setState(() => _finishing = true);
    if (withReminders) {
      try {
        await ref.read(notificationGatewayProvider).requestPermission();
      } on PlatformException catch (error) {
        debugPrint('Permission request failed: $error');
      }
      ref.invalidate(notificationAccessProvider);
    }
    await ref
        .read(settingsProvider.notifier)
        .change((settings) => settings.copyWith(onboarded: true));
  }

  @override
  Widget build(BuildContext context) {
    final tradition = ref.watch(settingsProvider.select((s) => s.tradition));
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.xl),
          children: [
            const SizedBox(height: Space.xl),
            Text(AppConfig.appName, style: context.type.headlineMedium),
            const SizedBox(height: Space.s),
            Text(
              'مواقيت الصلاة والأدعية، وتعمل من دون إنترنت.',
              style: context.type.bodyLarge,
            ),
            const SizedBox(height: Space.xxl),
            Text('أين تصلّي؟', style: context.type.titleMedium),
            const SizedBox(height: Space.s),
            const PlacePicker(),
            const SizedBox(height: Space.xl),
            Text('المواقيت والأذكار', style: context.type.titleMedium),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final option in Tradition.values)
                  ChoicePill(
                    label: S.tradition(option),
                    selected: option == tradition,
                    onTap: () => _selectTradition(option),
                  ),
              ],
            ),
            const SizedBox(height: Space.s),
            Text(
              'يبقى هذا الاختيار على هاتفك، ويمكنك تغييره لاحقًا.',
              style: context.type.bodySmall,
            ),
            const SizedBox(height: Space.xxl),
            const NoticeBanner(
              icon: AppIcons.bell,
              text: 'نحتاج إذن الإشعارات لننبّهك عند الصلاة والسحور والإفطار.',
            ),
            const SizedBox(height: Space.l),
            FilledButton(
              onPressed: _finishing
                  ? null
                  : () => unawaited(_finish(withReminders: true)),
              child: const Text('فعّل التذكيرات وابدأ'),
            ),
            TextButton(
              onPressed: _finishing
                  ? null
                  : () => unawaited(_finish(withReminders: false)),
              child: const Text('ابدأ من دون تذكيرات'),
            ),
          ],
        ),
      ),
    );
  }
}
