import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../lantern/lantern_providers.dart';
import '../prayer_times/domain/prayer.dart';
import 'dhikr_session.dart';

class AfterSalahScreen extends ConsumerStatefulWidget {
  const AfterSalahScreen({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const AfterSalahScreen(),
  );

  @override
  ConsumerState<AfterSalahScreen> createState() => _AfterSalahScreenState();
}

class _AfterSalahScreenState extends ConsumerState<AfterSalahScreen> {
  // Fixed when the screen opens, so the session does not change underneath
  // the user when the next prayer begins.
  late final Prayer _prayer;
  late final DateTime _date;
  late final DhikrRevision _revision;
  DhikrSession? _session;
  bool _failed = false;

  // Writes run one after another, so the last tap is always the one kept.
  Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)().toUtc();
    final schedule = ref.read(scheduleProvider);
    final current = schedule.current(now);
    _prayer = current?.prayer ?? Prayer.dhuhr;
    _date = current?.date ?? schedule.dateOf(now);
    _revision = ref.read(dhikrRevisionProvider.notifier);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final items = ref
          .read(contentProvider)
          .afterSalah(_prayer, ref.read(settingsProvider).tradition);
      final saved = await ref
          .read(dhikrProgressRepositoryProvider)
          .load(_date, _prayer);
      if (!mounted) return;
      setState(() {
        _failed = false;
        _session = DhikrSession.resume(items, saved);
      });
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _tap() {
    final before = _session!;
    if (before.isComplete) return;
    final after = before.tap();
    unawaited(
      after.index == before.index
          ? HapticFeedback.selectionClick()
          : HapticFeedback.mediumImpact(),
    );
    _update(after, before.index);
  }

  void _undo() {
    final after = _session!.undo();
    _update(after, after.index);
  }

  void _update(DhikrSession session, int changed) {
    setState(() => _session = session);
    final repository = ref.read(dhikrProgressRepositoryProvider);
    _enqueue(
      () => repository.save(
        _date,
        _prayer,
        session.items[changed].id,
        session.counts[changed],
      ),
    );
  }

  void _restart() {
    final repository = ref.read(dhikrProgressRepositoryProvider);
    setState(() => _session = DhikrSession.resume(_session!.items, const {}));
    _enqueue(() => repository.clear(_date, _prayer));
  }

  void _enqueue(Future<void> Function() write) {
    _writes = _writes.then((_) => write()).then((_) => _revision.bump()).catchError((
      Object error,
    ) {
      // Losing a saved count is not worth interrupting the dhikr.
      debugPrint('Could not save dhikr progress: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('بعد صلاة ${S.prayer(_prayer)}'),
        actions: [
          IconButton(
            tooltip: S.close,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(AppIcons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: _failed
            ? EmptyState.error(
                icon: AppIcons.warning,
                onRetry: () => unawaited(_load()),
              )
            : session == null
            ? const Center(child: CircularProgressIndicator())
            : session.items.isEmpty
            ? const EmptyState(
                icon: AppIcons.book,
                text: 'لا توجد أذكار لهذه الصلاة بعد.',
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Steps(total: session.items.length, done: session.index),
                    const SizedBox(height: Space.l),
                    Expanded(
                      child: session.isComplete
                          ? _Complete(onRestart: _restart)
                          : _Counter(session: session, onTap: _tap),
                    ),
                    const SizedBox(height: Space.l),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.colors.raised,
                        foregroundColor: context.colors.text,
                      ),
                      onPressed: session.canUndo ? _undo : null,
                      icon: const Icon(AppIcons.undo),
                      label: const Text('تراجع'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.total, required this.done});

  final int total;
  final int done;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'أنجزت $done من $total',
    child: Row(
      spacing: 6,
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: AnimatedContainer(
              duration: Motion.of(context),
              curve: Motion.curve,
              height: 4,
              decoration: BoxDecoration(
                color: i <= done ? context.colors.primary : context.colors.raised,
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Counter extends ConsumerWidget {
  const _Counter({required this.session, required this.onTap});

  final DhikrSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(settingsProvider.select((s) => s.duaTextSize));
    final item = session.item;
    final colors = context.colors;
    // Short phrases are shown larger, long passages at the chosen size.
    final size = item.text.length <= 40 ? textSize * 1.5 : textSize;

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      label: item.text,
      value: '${session.count} من ${item.repeat}',
      hint: 'اضغط للعدّ',
      child: Material(
        color: colors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              key: ValueKey(item.id),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DuaText(item.text, size: size, align: TextAlign.center),
                      const SizedBox(height: Space.xl),
                      Container(
                        width: 168,
                        height: 168,
                        padding: const EdgeInsets.all(Space.xl),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.background,
                          border: Border.all(color: colors.raised, width: 8),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            children: [
                              LtrText(
                                '${session.count}',
                                style: context.type.displayMedium?.copyWith(
                                  color: colors.accent,
                                ),
                              ),
                              Text(
                                'من ${item.repeat}',
                                style: context.type.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      SourceLine(
                        item.source,
                        url: item.sourceUrl,
                        centered: true,
                        style: context.type.labelSmall,
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        'المس في أي مكان للعدّ',
                        style: context.type.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Complete extends StatelessWidget {
  const _Complete({required this.onRestart});

  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: EmptyState(
      icon: AppIcons.checkCircle,
      text: 'اكتملت الأذكار. تقبّل الله.',
      actionLabel: 'البدء من جديد',
      onAction: onRestart,
    ),
  );
}
