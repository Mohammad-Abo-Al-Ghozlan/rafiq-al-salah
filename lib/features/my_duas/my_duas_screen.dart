import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import 'dua_editor_screen.dart';
import 'my_dua.dart';

class MyDuasScreen extends ConsumerWidget {
  const MyDuasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duas = ref.watch(myDuasProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(S.myDuas, style: context.type.headlineMedium),
                  ),
                ),
                IconButton(
                  tooltip: 'إضافة دعاء',
                  onPressed: () => _open(context),
                  icon: const Icon(AppIcons.plus),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'تبقى على هاتفك ولا تُرسَل إلى خوادمنا.',
              style: context.type.bodySmall,
            ),
          ),
          Expanded(
            child: switch (duas) {
              AsyncData(:final value) when value.isEmpty => EmptyState(
                icon: AppIcons.heart,
                text: 'اكتب دعاءً تريد تذكّره في أوقات الاستجابة.',
                actionLabel: 'أضف أول دعاء',
                onAction: () => _open(context),
              ),
              AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.m),
                itemBuilder: (context, index) => _DuaTile(
                  key: ValueKey(value[index].id),
                  dua: value[index],
                ),
              ),
              AsyncError() => EmptyState.error(
                icon: AppIcons.warning,
                onRetry: () => ref.invalidate(myDuasProvider),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }

  static void _open(BuildContext context, [MyDua? dua]) =>
      Navigator.of(context).push(DuaEditorScreen.route(dua));
}

class _DuaTile extends ConsumerWidget {
  const _DuaTile({required this.dua, super.key});

  final MyDua dua;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(settingsProvider.select((s) => s.duaTextSize));
    final moment = dua.moment;
    return AppCard(
      onTap: () => MyDuasScreen._open(context, dua),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DuaText(dua.text, size: textSize),
          Row(
            children: [
              if (moment != null) ...[
                Icon(AppIcons.bell, size: 18, color: context.colors.accent),
                const SizedBox(width: Space.xs),
              ],
              Expanded(
                child: Text(
                  moment == null ? 'بدون تذكير' : S.duaMoment(moment),
                  style: context.type.bodySmall,
                ),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: () => unawaited(_delete(context, ref)),
                icon: Icon(AppIcons.trash, color: context.colors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(myDuasProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.delete(dua.id);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('تعذّر حذف الدعاء. حاول مجددًا.')),
      );
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('حُذف الدعاء'),
          persist: false,
          action: SnackBarAction(
            label: 'تراجع',
            onPressed: () => unawaited(controller.save(dua)),
          ),
        ),
      );
  }
}
