import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import 'hadith.dart';

class HadithScreen extends ConsumerWidget {
  const HadithScreen(this.hadith, {super.key});

  static const String title = 'الحديث وشرحه';

  static Route<void> route(Hadith hadith) =>
      MaterialPageRoute<void>(builder: (_) => HadithScreen(hadith));

  final Hadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(settingsProvider.select((s) => s.duaTextSize));
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.xs),
      child: Semantics(
        header: true,
        child: Text(text, style: context.type.titleMedium),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DuaText(hadith.text, size: textSize),
            const SizedBox(height: Space.s),
            Text(
              '${hadith.takhrij} · ${hadith.grade}',
              style: context.type.bodySmall,
            ),
            heading('الشرح'),
            Text(hadith.explanation, style: context.type.bodyLarge),
            heading('من فوائد الحديث'),
            Text(hadith.benefits, style: context.type.bodyLarge),
            const SizedBox(height: Space.xl),
            SourceLine(
              Hadith.source,
              url: hadith.link,
              style: context.type.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
