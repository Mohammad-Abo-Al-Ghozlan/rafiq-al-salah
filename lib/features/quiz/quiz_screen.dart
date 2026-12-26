import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../content/domain/content_models.dart';
import 'quiz_repository.dart';

class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const QuizScreen(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(ramadanDayProvider);
    final question = ref.watch(contentProvider).questionFor(day);
    final answers = ref.watch(quizAnswersProvider);
    final beforeRamadan =
        ref
            .watch(scheduleProvider)
            .ramadan
            .daysUntil(ref.watch(todayProvider)) !=
        null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(day == null ? S.quiz : '${S.quiz} · رمضان $day'),
        actions: [
          IconButton(
            tooltip: S.close,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(AppIcons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: question == null
            ? EmptyState(
                icon: AppIcons.moon,
                text: beforeRamadan
                    ? 'يبدأ سؤال اليوم مع أول يوم من رمضان.'
                    : 'لا يوجد سؤال لهذا اليوم.',
              )
            : switch (answers) {
                AsyncData(:final value) => _QuestionView(
                  key: ValueKey(question.id),
                  question: question,
                  answer: value
                      .where((answer) => answer.day == question.day)
                      .firstOrNull,
                ),
                AsyncError() => EmptyState.error(
                  icon: AppIcons.warning,
                  onRetry: () => ref.invalidate(quizAnswersProvider),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
      ),
    );
  }
}

class _QuestionView extends ConsumerStatefulWidget {
  const _QuestionView({
    required this.question,
    required this.answer,
    super.key,
  });

  final QuizQuestion question;
  final QuizAnswer? answer;

  @override
  ConsumerState<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends ConsumerState<_QuestionView> {
  final GlobalKey _cardKey = GlobalKey();
  bool _saving = false;
  bool _sharing = false;

  Future<void> _pick(int index) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(quizAnswersProvider.notifier)
          .answer(widget.question, index);
      unawaited(HapticFeedback.lightImpact());
    } on Exception {
      if (mounted) showMessage(context, 'تعذّر حفظ الإجابة. حاول مجددًا.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_sharing) return;
    // iPad needs to know where the share sheet should appear.
    final button = buttonContext.findRenderObject()! as RenderBox;
    final origin = button.localToGlobal(Offset.zero) & button.size;
    setState(() => _sharing = true);
    try {
      final card =
          _cardKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await card.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw const FormatException('Empty image');
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(data.buffer.asUint8List(), mimeType: 'image/png'),
          ],
          fileNameOverrides: const ['ramadan-quiz.png'],
          sharePositionOrigin: origin,
        ),
      );
    } on Exception {
      if (mounted) showMessage(context, 'تعذّرت المشاركة. حاول مجددًا.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final answer = widget.answer;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Semantics(
          header: true,
          child: Text(
            question.question,
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 30,
              height: 1.7,
              color: context.colors.text,
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        for (final (index, option) in question.options.indexed) ...[
          _Option(
            label: option,
            state: answer == null
                ? _OptionState.idle
                : index == question.answerIndex
                ? _OptionState.correct
                : index == answer.chosen
                ? _OptionState.wrong
                : _OptionState.idle,
            onTap: answer != null || _saving
                ? null
                : () => unawaited(_pick(index)),
          ),
          const SizedBox(height: Space.m),
        ],
        if (answer != null) ...[
          Semantics(
            liveRegion: true,
            child: AppCard(
              color: context.colors.raised,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(question.explanation, style: context.type.bodyLarge),
                  const SizedBox(height: Space.s),
                  Text(
                    question.review == null
                        ? '${question.source} · بانتظار المراجعة'
                        : question.source,
                    style: context.type.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          RepaintBoundary(
            key: _cardKey,
            child: _ShareCard(
              day: question.day,
              correct: answer.correct,
              streak: ref.watch(quizStreakProvider),
            ),
          ),
          const SizedBox(height: Space.l),
          Builder(
            builder: (buttonContext) => FilledButton.icon(
              onPressed: _sharing
                  ? null
                  : () => unawaited(_share(buttonContext)),
              icon: const Icon(AppIcons.share),
              label: const Text('شارك نتيجتك'),
            ),
          ),
        ],
      ],
    );
  }
}

enum _OptionState { idle, correct, wrong }

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.state, this.onTap});

  final String label;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (color, icon, word) = switch (state) {
      _OptionState.idle => (colors.surface, null, null),
      _OptionState.correct => (colors.primary, AppIcons.checkCircle, 'صحيح'),
      _OptionState.wrong => (colors.danger, AppIcons.xCircle, 'خطأ'),
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: color, width: 1.5),
          ),
          child: AppCard(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: context.type.titleMedium)),
                  if (icon != null && word != null) ...[
                    Icon(icon, color: color),
                    const SizedBox(width: Space.xs),
                    Text(
                      word,
                      style: context.type.bodyMedium?.copyWith(color: color),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Always uses the night palette, so shared images look the same everywhere.
/// It never contains the answer.
class _ShareCard extends StatelessWidget {
  const _ShareCard({
    required this.day,
    required this.correct,
    required this.streak,
  });

  final int day;
  final bool correct;
  final int streak;

  @override
  Widget build(BuildContext context) {
    const colors = AppColors.night;
    TextStyle style(double size, Color color, [FontWeight? weight]) =>
        TextStyle(
          fontFamily: 'PlexArabic',
          fontSize: size,
          height: 1.5,
          color: color,
          fontWeight: weight ?? FontWeight.w400,
        );
    return MediaQuery.withNoTextScaling(
      child: Container(
        padding: const EdgeInsets.all(Space.xl),
        color: colors.background,
        child: Column(
          children: [
            Text('${S.quiz} · رمضان $day', style: style(14, colors.accent)),
            Text(
              correct ? 'أجبت إجابة صحيحة' : 'شاركت في سؤال اليوم',
              textAlign: TextAlign.center,
              style: style(24, colors.text, FontWeight.w600),
            ),
            Text('$streak', style: style(56, colors.primary, FontWeight.w300)),
            Text('أيام متتالية', style: style(14, colors.muted)),
            const SizedBox(height: Space.m),
            Text(AppConfig.appName, style: style(14, colors.text)),
          ],
        ),
      ),
    );
  }
}
