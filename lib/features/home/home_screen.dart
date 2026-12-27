import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/shell.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../shared/signature_footer.dart';
import '../../shared/widgets.dart';
import '../after_salah/after_salah_screen.dart';
import '../content/domain/content_models.dart';
import '../lantern/lantern_card.dart';
import '../prayer_times/domain/prayer.dart';
import '../prayer_times/domain/prayer_schedule.dart';
import '../quiz/quiz_screen.dart';
import 'hero_state.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const String _iftarDuaId = 'ramadan-iftar';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final schedule = ref.watch(scheduleProvider);
    final hero = HeroState.at(now, schedule);
    final current = schedule.current(now);
    final dua = _duaOfTheMoment(ref, hero);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _Header(),
          const SizedBox(height: Space.l),
          const _NotificationNotice(),
          if (hero == null)
            const NoticeBanner(icon: AppIcons.warning, text: S.noTimes)
          else ...[
            _HeroCard(hero: hero, schedule: schedule),
            const SizedBox(height: Space.m),
            _TimesStrip(schedule: schedule, highlighted: hero.prayer),
          ],
          const SizedBox(height: Space.m),
          if (current != null) _AfterSalahCard(prayer: current.prayer),
          const SizedBox(height: Space.m),
          const LanternCard(),
          const SizedBox(height: Space.m),
          if (dua != null) _DuaCard(item: dua),
          const SizedBox(height: Space.m),
          const _QuizCard(),
          const SignatureFooter(),
        ],
      ),
    );
  }

  DhikrItem? _duaOfTheMoment(WidgetRef ref, HeroState? hero) {
    final content = ref.watch(contentProvider);
    final tradition = ref.watch(settingsProvider.select((s) => s.tradition));
    if (hero?.kind == HeroKind.iftar) {
      for (final item in content.inCategory(DhikrCategory.ramadan, tradition)) {
        if (item.id == _iftarDuaId) return item;
      }
    }
    final pool = [
      ...content.inCategory(DhikrCategory.quran, tradition),
      ...content.inCategory(DhikrCategory.general, tradition),
    ];
    if (pool.isEmpty) return null;
    final day = ref.watch(todayProvider).difference(DateTime.utc(2026)).inDays;
    return pool[day % pool.length];
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final schedule = ref.watch(scheduleProvider);
    final ramadanDay = ref.watch(ramadanDayProvider);
    final daysUntil = schedule.ramadan.daysUntil(today);
    final title = ramadanDay != null
        ? 'رمضان $ramadanDay'
        : daysUntil != null && daysUntil <= 60
        ? '${S.daysLeft(daysUntil)} على رمضان'
        : S.weekday(today);
    final showExpected =
        !schedule.ramadan.confirmed &&
        (ramadanDay != null || (daysUntil != null && daysUntil <= 60));

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: context.type.titleLarge),
              ),
              Text(
                '${schedule.place.name} · ${S.weekday(today)} ${S.shortDate(today)}',
                style: context.type.bodySmall,
              ),
            ],
          ),
        ),
        if (showExpected)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.xs,
            ),
            decoration: ShapeDecoration(
              color: context.colors.raised,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'التاريخ متوقّع',
              style: context.type.labelSmall?.copyWith(
                color: context.colors.accent,
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationNotice extends ConsumerWidget {
  const _NotificationNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(notificationAccessProvider).value;
    if (access == null || (access.enabled && access.exact)) {
      return const SizedBox.shrink();
    }
    final gateway = ref.read(notificationGatewayProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: access.enabled
          ? NoticeBanner(
              icon: AppIcons.bell,
              text: 'قد تتأخر التذكيرات. فعّل المنبّهات الدقيقة.',
              actionLabel: 'تفعيل',
              onAction: () => unawaited(gateway.requestExactAlarms()),
            )
          : NoticeBanner(
              icon: AppIcons.bell,
              text: 'التذكيرات متوقّفة، ولن يصلك تنبيه الصلاة.',
              actionLabel: 'تفعيل',
              onAction: () => unawaited(gateway.openSettings()),
            ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.hero, required this.schedule});

  final HeroState hero;
  final PrayerSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = switch (hero.kind) {
      HeroKind.iftar => 'متبقٍّ على الإفطار',
      HeroKind.fajr => 'متبقٍّ على الفجر وبدء الصيام',
      HeroKind.prayer => 'متبقٍّ على صلاة ${S.prayer(hero.prayer)}',
    };
    final time = formatTime(schedule.toLocal(hero.time));
    final remaining = hero.remaining;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label ${S.spokenDuration(remaining)}، الساعة $time',
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: colors.text.withValues(alpha: 0.05),
          border: Border.all(color: colors.text.withValues(alpha: 0.08)),
          borderRadius: const BorderRadius.all(Radius.circular(26)),
        ),
        child: AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(label, style: context.type.bodySmall),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: LtrText(
                  '${two(remaining.inHours)}:${two(remaining.inMinutes % 60)}',
                  style: context.type.displayMedium?.copyWith(
                    color: colors.accent,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(S.prayer(hero.prayer), style: context.type.bodyLarge),
                  const SizedBox(width: Space.s),
                  LtrText(time, style: context.type.bodyLarge),
                ],
              ),
              const SizedBox(height: Space.m),
              LinearProgressIndicator(
                value: hero.progress,
                minHeight: 4,
                color: colors.primary,
                backgroundColor: colors.raised,
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimesStrip extends ConsumerWidget {
  const _TimesStrip({required this.schedule, required this.highlighted});

  final PrayerSchedule schedule;
  final Prayer highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = schedule.day(ref.watch(todayProvider));
    if (day == null) return const SizedBox.shrink();
    final colors = context.colors;
    return Row(
      children: [
        for (final prayer in Prayer.obligatory)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: Space.s),
              decoration: BoxDecoration(
                color: prayer == highlighted ? colors.raised : colors.surface,
                border: Border.all(
                  color: prayer == highlighted
                      ? colors.accent
                      : colors.surface,
                ),
                borderRadius: AppRadius.control,
              ),
              child: MergeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(
                        S.prayer(prayer),
                        style: context.type.labelSmall?.copyWith(
                          color: prayer == highlighted ? colors.accent : null,
                        ),
                      ),
                      LtrText(
                        formatTime(schedule.toLocal(day[prayer])),
                        style: context.type.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AfterSalahCard extends StatelessWidget {
  const _AfterSalahCard({required this.prayer});

  final Prayer prayer;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onPrimary;
    return AppCard(
      color: context.colors.primary,
      onTap: () => Navigator.of(context).push(AfterSalahScreen.route()),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.afterSalah,
                  style: context.type.titleMedium?.copyWith(color: color),
                ),
                Text(
                  'بعد صلاة ${S.prayer(prayer)}',
                  style: context.type.bodySmall?.copyWith(color: color),
                ),
              ],
            ),
          ),
          Icon(AppIcons.forward, color: color),
        ],
      ),
    );
  }
}

class _DuaCard extends ConsumerWidget {
  const _DuaCard({required this.item});

  final DhikrItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppCard(
    onTap: () => ref.read(shellTabProvider.notifier).select(ShellTab.adhkar),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          item.title,
          style: context.type.labelSmall?.copyWith(
            color: context.colors.accent,
          ),
        ),
        DuaText(item.text, size: 22),
        SourceLine(
          item.source,
          url: item.sourceUrl,
          style: context.type.labelSmall,
        ),
      ],
    ),
  );
}

class _QuizCard extends ConsumerWidget {
  const _QuizCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(ramadanDayProvider);
    if (day == null) return const SizedBox.shrink();
    final hasQuestion = ref.watch(
      contentProvider.select((content) => content.questionFor(day) != null),
    );
    if (!hasQuestion) return const SizedBox.shrink();
    final answers = ref.watch(quizAnswersProvider).value ?? const [];
    final answered = answers.any((answer) => answer.day == day);
    final streak = ref.watch(quizStreakProvider);
    return AppCard(
      onTap: () => Navigator.of(context).push(QuizScreen.route()),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.quiz, style: context.type.titleMedium),
                Text(
                  answered ? 'أجبت اليوم' : 'سؤال جديد بانتظارك',
                  style: context.type.bodySmall,
                ),
              ],
            ),
          ),
          if (streak > 0)
            MergeSemantics(
              child: Column(
                children: [
                  Text(
                    '$streak',
                    style: context.type.titleLarge?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                  Text('أيام متتالية', style: context.type.labelSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
