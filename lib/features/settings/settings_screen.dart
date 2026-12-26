import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../prayer_times/domain/calculation_method.dart';
import '../prayer_times/domain/prayer.dart';
import 'app_settings.dart';
import 'place_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    void change(AppSettings Function(AppSettings) update) =>
        unawaited(ref.read(settingsProvider.notifier).change(update));

    return Scaffold(
      appBar: AppBar(title: const Text(S.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            const _Title('الموقع'),
            const PlacePicker(),
            const _Title('المواقيت'),
            _Group(
              children: [
                _ChoiceTile<CalculationMethod>(
                  title: 'طريقة الحساب',
                  value: settings.method,
                  options: CalculationMethod.values,
                  label: S.method,
                  onChanged: (method) =>
                      change((s) => s.copyWith(method: method)),
                ),
                SwitchListTile(
                  title: const Text('العصر على المذهب الحنفي'),
                  value: settings.hanafiAsr,
                  onChanged: (value) =>
                      change((s) => s.copyWith(hanafiAsr: value)),
                ),
                _ChoiceTile<int>(
                  title: 'بداية رمضان',
                  value: settings.ramadanOffset,
                  options: const [-1, 0, 1],
                  label: (offset) => switch (offset) {
                    -1 => 'قبل التاريخ المعلن بيوم',
                    1 => 'بعد التاريخ المعلن بيوم',
                    _ => 'التاريخ المعلن',
                  },
                  onChanged: (offset) =>
                      change((s) => s.copyWith(ramadanOffset: offset)),
                ),
              ],
            ),
            const _Title('تعديل الدقائق'),
            _Group(
              children: [
                for (final prayer in Prayer.values)
                  _AdjustmentTile(
                    prayer: prayer,
                    minutes: settings.adjustments[prayer] ?? 0,
                    onChanged: (minutes) => change(
                      (s) => s.copyWith(
                        adjustments: {...s.adjustments, prayer: minutes},
                      ),
                    ),
                  ),
              ],
            ),
            const _Title('التذكيرات'),
            const _ReminderStatus(),
            _Group(
              children: [
                for (final prayer in Prayer.obligatory)
                  SwitchListTile(
                    title: Text('صلاة ${S.prayer(prayer)}'),
                    value: settings.prayerAlerts.contains(prayer),
                    onChanged: (enabled) => change(
                      (s) => s.copyWith(
                        prayerAlerts: enabled
                            ? {...s.prayerAlerts, prayer}
                            : s.prayerAlerts.difference({prayer}),
                      ),
                    ),
                  ),
                SwitchListTile(
                  title: const Text('السحور في رمضان'),
                  value: settings.suhoorAlert,
                  onChanged: (value) =>
                      change((s) => s.copyWith(suhoorAlert: value)),
                ),
                if (settings.suhoorAlert)
                  _ChoiceTile<int>(
                    title: 'موعد تذكير السحور',
                    value: settings.suhoorLeadMinutes,
                    options: AppSettings.suhoorLeadOptions,
                    label: (minutes) => 'قبل الفجر بـ $minutes دقيقة',
                    onChanged: (minutes) =>
                        change((s) => s.copyWith(suhoorLeadMinutes: minutes)),
                  ),
                SwitchListTile(
                  title: const Text('أدعيتي المحفوظة'),
                  value: settings.duaAlerts,
                  onChanged: (value) =>
                      change((s) => s.copyWith(duaAlerts: value)),
                ),
                SwitchListTile(
                  title: const Text('سؤال اليوم في رمضان'),
                  value: settings.quizAlert,
                  onChanged: (value) =>
                      change((s) => s.copyWith(quizAlert: value)),
                ),
              ],
            ),
            const _Title('المحتوى والعرض'),
            _Group(
              children: [
                _ChoiceTile<Tradition>(
                  title: 'أذكار',
                  value: settings.tradition,
                  options: Tradition.values,
                  label: S.tradition,
                  onChanged: (value) =>
                      change((s) => s.copyWith(tradition: value)),
                ),
                _ChoiceTile<AppThemeMode>(
                  title: 'المظهر',
                  value: settings.themeMode,
                  options: AppThemeMode.values,
                  label: S.themeMode,
                  onChanged: (value) =>
                      change((s) => s.copyWith(themeMode: value)),
                ),
                _TextSizeTile(size: settings.duaTextSize),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
    child: Semantics(
      header: true,
      child: Text(text, style: context.type.titleMedium),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: Space.xs),
    child: Column(children: children),
  );
}

class _ChoiceTile<T> extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.value,
    required this.options,
    required this.label,
    required this.onChanged,
  });

  final String title;
  final T value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(label(value), style: context.type.bodySmall),
    trailing: Icon(AppIcons.forward, size: 20, color: context.colors.muted),
    onTap: () async {
      final picked = await showChoiceSheet<T>(
        context,
        title: title,
        options: options,
        selected: value,
        label: label,
      );
      if (picked != null) onChanged(picked);
    },
  );
}

class _AdjustmentTile extends StatelessWidget {
  const _AdjustmentTile({
    required this.prayer,
    required this.minutes,
    required this.onChanged,
  });

  final Prayer prayer;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final name = S.prayer(prayer);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: Space.l),
      child: Row(
        children: [
          Expanded(child: Text(name, style: context.type.bodyLarge)),
          IconButton(
            tooltip: 'تأخير $name دقيقة',
            onPressed: minutes < AppSettings.maxAdjustment
                ? () => onChanged(minutes + 1)
                : null,
            icon: const Icon(AppIcons.plus),
          ),
          SizedBox(
            width: 44,
            child: Center(
              child: LtrText(
                minutes > 0 ? '+$minutes' : '$minutes',
                style: context.type.titleMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: 'تقديم $name دقيقة',
            onPressed: minutes > -AppSettings.maxAdjustment
                ? () => onChanged(minutes - 1)
                : null,
            icon: const Icon(AppIcons.minus),
          ),
        ],
      ),
    );
  }
}

class _ReminderStatus extends ConsumerWidget {
  const _ReminderStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(notificationAccessProvider).value;
    final gateway = ref.read(notificationGatewayProvider);
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (access != null && !access.enabled)
            NoticeBanner(
              icon: AppIcons.warning,
              text: 'الإشعارات متوقّفة من إعدادات الجهاز.',
              actionLabel: 'تفعيل',
              onAction: () => unawaited(gateway.openSettings()),
            )
          else if (access != null && !access.exact)
            NoticeBanner(
              icon: AppIcons.warning,
              text: 'المنبّهات الدقيقة متوقّفة، وقد تصل التذكيرات متأخرة.',
              actionLabel: 'تفعيل',
              onAction: () => unawaited(gateway.requestExactAlarms()),
            ),
          if (isAndroid)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                'إذا لم تصلك التذكيرات على هاتف سامسونغ أو شاومي أو هواوي، '
                'فاستثنِ التطبيق من توفير البطارية واسمح له بالعمل في الخلفية '
                'من إعدادات الهاتف.',
                style: context.type.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

/// Keeps the value locally while dragging, and saves once at the end.
class _TextSizeTile extends ConsumerStatefulWidget {
  const _TextSizeTile({required this.size});

  final double size;

  @override
  ConsumerState<_TextSizeTile> createState() => _TextSizeTileState();
}

class _TextSizeTileState extends ConsumerState<_TextSizeTile> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final size = _dragging ?? widget.size;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('حجم خط الأدعية', style: context.type.bodyLarge),
          Slider(
            value: size,
            min: AppSettings.minDuaSize,
            max: AppSettings.maxDuaSize,
            divisions: 9,
            label: '${size.round()}',
            semanticFormatterCallback: (value) => '${value.round()}',
            onChanged: (value) => setState(() => _dragging = value),
            onChangeEnd: (value) {
              setState(() => _dragging = null);
              unawaited(
                ref
                    .read(settingsProvider.notifier)
                    .change((s) => s.copyWith(duaTextSize: value)),
              );
            },
          ),
          DuaText('سُبْحَانَ اللّٰهِ', size: size, align: TextAlign.center),
        ],
      ),
    );
  }
}
