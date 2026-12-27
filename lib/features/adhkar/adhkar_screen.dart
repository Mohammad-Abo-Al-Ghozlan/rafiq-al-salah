import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../content/domain/content_models.dart';
import '../hadith/hadith_providers.dart';
import '../hadith/hadith_screen.dart';

class AdhkarScreen extends ConsumerStatefulWidget {
  const AdhkarScreen({super.key});

  @override
  ConsumerState<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends ConsumerState<AdhkarScreen> {
  static const List<DhikrCategory> _categories = [
    DhikrCategory.ramadan,
    DhikrCategory.afterSalah,
    DhikrCategory.quran,
    DhikrCategory.general,
  ];

  DhikrCategory _category = DhikrCategory.ramadan;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final tradition = ref.watch(settingsProvider.select((s) => s.tradition));
    final textSize = ref.watch(settingsProvider.select((s) => s.duaTextSize));
    final items = content.inCategory(_category, tradition);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, Space.m),
            child: Semantics(
              header: true,
              child: Text(S.adhkar, style: context.type.headlineMedium),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              spacing: Space.s,
              children: [
                for (final category in _categories)
                  ChoicePill(
                    label: S.category(category),
                    selected: category == _category,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: AppIcons.book,
                    text: 'لا توجد أدعية في هذا القسم بعد.',
                  )
                : ListView.separated(
                    key: ValueKey(_category),
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Space.m),
                    itemBuilder: (context, index) =>
                        _DhikrCard(item: items[index], textSize: textSize),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DhikrCard extends ConsumerWidget {
  const _DhikrCard({required this.item, required this.textSize});

  final DhikrItem item;
  final double textSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hadith = ref.watch(hadithsProvider).value?[item.hadithId];
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.repeat > 1
                      ? '${item.title} · ${item.repeat} مرة'
                      : item.title,
                  style: context.type.bodySmall?.copyWith(
                    color: context.colors.accent,
                  ),
                ),
                DuaText(item.text, size: textSize),
                const SizedBox(height: Space.s),
                SourceLine(
                  item.review == null
                      ? '${item.source} · بانتظار المراجعة'
                      : item.source,
                  url: item.sourceUrl,
                  style: context.type.bodySmall,
                ),
              ],
            ),
          ),
          if (hadith != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context).push(HadithScreen.route(hadith)),
                child: const Text(HadithScreen.title),
              ),
            ),
        ],
      ),
    );
  }
}
