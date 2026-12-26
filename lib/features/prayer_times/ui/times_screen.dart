import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/strings.dart';
import '../../../app/theme.dart';
import '../../../core/dates.dart';
import '../../../shared/widgets.dart';
import '../domain/prayer_schedule.dart';
import '../domain/prayer.dart';

enum _Range { ramadan, month }

class TimesScreen extends ConsumerStatefulWidget {
  const TimesScreen({super.key});

  @override
  ConsumerState<TimesScreen> createState() => _TimesScreenState();
}

class _TimesScreenState extends ConsumerState<TimesScreen> {
  _Range _range = _Range.ramadan;

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(scheduleProvider);
    final today = ref.watch(todayProvider);
    final isRamadan = _range == _Range.ramadan;
    final first = isRamadan
        ? schedule.ramadan.start
        : DateTime.utc(today.year, today.month);
    final count = isRamadan
        ? schedule.ramadan.days
        : DateTime.utc(today.year, today.month + 1, 0).day;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(S.times, style: context.type.headlineMedium),
                ),
                Text(
                  '${schedule.place.name} · ${S.method(schedule.method)}',
                  style: context.type.bodySmall,
                ),
                const SizedBox(height: Space.m),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    ChoicePill(
                      label: 'إمساكية رمضان',
                      selected: isRamadan,
                      onTap: () => setState(() => _range = _Range.ramadan),
                    ),
                    ChoicePill(
                      label: S.month(today),
                      selected: !isRamadan,
                      onTap: () => setState(() => _range = _Range.month),
                    ),
                  ],
                ),
                if (isRamadan && !schedule.ramadan.confirmed) ...[
                  const SizedBox(height: Space.s),
                  Text(
                    'بداية رمضان متوقّعة وتُثبَّت بعد رؤية الهلال.',
                    style: context.type.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const _HeaderRow(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: Space.xl),
              itemCount: count,
              itemBuilder: (context, index) {
                final date = addDays(first, index);
                return _DayRow(
                  schedule: schedule,
                  date: date,
                  number: index + 1,
                  isToday: date == today,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Cells extends StatelessWidget {
  const _Cells({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final child in children)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
    ],
  );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      color: context.colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.s),
      child: _Cells(
        children: [
          Text('اليوم', style: context.type.labelSmall),
          for (final prayer in Prayer.values)
            Text(S.prayer(prayer), style: context.type.labelSmall),
        ],
      ),
    ),
  );
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.schedule,
    required this.date,
    required this.number,
    required this.isToday,
  });

  final PrayerSchedule schedule;
  final DateTime date;
  final int number;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final day = schedule.day(date);
    final colors = context.colors;
    String time(Prayer prayer) =>
        day == null ? '-' : formatTime(schedule.toLocal(day[prayer]));

    return Semantics(
      container: true,
      excludeSemantics: true,
      selected: isToday,
      label: [
        '${S.weekday(date)} ${S.shortDate(date)}',
        for (final prayer in Prayer.values) '${S.prayer(prayer)} ${time(prayer)}',
      ].join('، '),
      child: Container(
        color: isToday ? colors.raised : null,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.xs),
        child: _Cells(
          children: [
            Column(
              children: [
                Text(
                  '$number',
                  style: context.type.titleMedium?.copyWith(
                    color: isToday ? colors.accent : null,
                  ),
                ),
                Text(S.shortDate(date), style: context.type.labelSmall),
              ],
            ),
            for (final prayer in Prayer.values)
              LtrText(time(prayer), style: context.type.bodyMedium),
          ],
        ),
      ),
    );
  }
}
