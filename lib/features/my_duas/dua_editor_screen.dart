import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import 'my_dua.dart';

class DuaEditorScreen extends ConsumerStatefulWidget {
  const DuaEditorScreen({this.dua, super.key});

  /// Null when adding a new du'a.
  final MyDua? dua;

  static Route<void> route([MyDua? dua]) => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => DuaEditorScreen(dua: dua),
  );

  @override
  ConsumerState<DuaEditorScreen> createState() => _DuaEditorScreenState();
}

class _DuaEditorScreenState extends ConsumerState<DuaEditorScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _text = TextEditingController(
    text: widget.dua?.text,
  );
  late DuaMoment? _moment = widget.dua?.moment;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final controller = ref.read(myDuasProvider.notifier);
    final existing = widget.dua;
    try {
      if (existing == null) {
        await controller.add(_text.text, _moment);
      } else {
        await controller.save(
          MyDua(
            id: existing.id,
            text: _text.text.trim(),
            moment: _moment,
            createdAt: existing.createdAt,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'تعذّر حفظ الدعاء. حاول مجددًا.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: Text(widget.dua == null ? 'دعاء جديد' : 'تعديل الدعاء'),
      actions: [
        IconButton(
          tooltip: S.close,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(AppIcons.close),
        ),
      ],
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _text,
              autofocus: widget.dua == null,
              minLines: 5,
              maxLines: 12,
              maxLength: MyDua.maxLength,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(hintText: 'اكتب دعاءك هنا'),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'اكتب الدعاء أولًا' : null,
            ),
            const SizedBox(height: Space.l),
            Text('ذكّرني', style: context.type.titleMedium),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                ChoicePill(
                  label: 'بدون تذكير',
                  selected: _moment == null,
                  onTap: () => setState(() => _moment = null),
                ),
                for (final moment in DuaMoment.values)
                  ChoicePill(
                    label: S.duaMoment(moment),
                    selected: _moment == moment,
                    onTap: () => setState(() => _moment = moment),
                  ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: _saving ? null : () => unawaited(_save()),
              child: const Text(S.save),
            ),
          ],
        ),
      ),
    ),
  );
}
