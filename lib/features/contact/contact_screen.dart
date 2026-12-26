import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import 'contact_message.dart';
import 'contact_service.dart';

class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const ContactScreen());

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _message = TextEditingController();
  Set<ContactField> _rejected = const {};
  ContactResult? _done;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    _rejected = const {};
    if (!_form.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      final result = await ref
          .read(contactServiceProvider)
          .submit(
            ContactMessage(
              id: const Uuid().v4(),
              name: _name.text.trim(),
              email: _email.text.trim(),
              message: _message.text.trim(),
              createdAt: ref.read(clockProvider)().toUtc(),
            ),
          );
      if (!mounted) return;
      switch (result) {
        case ContactRejected(:final fields):
          setState(() => _rejected = fields);
          _form.currentState!.validate();
          if (fields.isEmpty) {
            showMessage(context, 'لم يقبل الخادم الرسالة. راجعها وحاول مجددًا.');
          }
        case ContactSent() || ContactQueued():
          setState(() => _done = result);
      }
    } on Exception {
      if (mounted) showMessage(context, 'تعذّر حفظ الرسالة. حاول مجددًا.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String? Function(String?) _validator(
    ContactField field,
    String? Function(String?) rule,
  ) => (value) =>
      rule(value) ??
      (_rejected.contains(field) ? 'لم يقبل الخادم هذه القيمة' : null);

  @override
  Widget build(BuildContext context) {
    final available = ref.watch(contactServiceProvider).isAvailable;
    return Scaffold(
      appBar: AppBar(title: const Text(S.contact)),
      body: SafeArea(
        child: !available
            ? const EmptyState(
                icon: AppIcons.envelope,
                text: 'نموذج التواصل غير مفعّل في هذه النسخة.',
              )
            : switch (_done) {
                ContactSent() => _Result(
                  icon: AppIcons.checkCircle,
                  text: 'وصلت رسالتك. شكرًا لك.',
                  onClose: () => Navigator.of(context).pop(),
                ),
                ContactQueued(:final rateLimited) => _Result(
                  icon: AppIcons.clock,
                  text: rateLimited
                      ? 'الخادم مشغول الآن. حفظنا رسالتك وسنرسلها لاحقًا عند فتح التطبيق.'
                      : 'لا يوجد اتصال الآن. حفظنا رسالتك وسنرسلها عند فتح التطبيق مع توفّر الإنترنت.',
                  onClose: () => Navigator.of(context).pop(),
                ),
                _ => _buildForm(context),
              },
      ),
    );
  }

  Widget _buildForm(BuildContext context) => Form(
    key: _form,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'لاحظت خطأً في وقت أو دعاء؟ أخبرنا.',
          style: context.type.bodyMedium?.copyWith(
            color: context.colors.muted,
          ),
        ),
        const SizedBox(height: Space.l),
        _Labelled(
          label: 'الاسم',
          child: TextFormField(
            controller: _name,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            validator: _validator(ContactField.name, ContactRules.name),
          ),
        ),
        _Labelled(
          label: 'البريد الإلكتروني',
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            validator: _validator(ContactField.email, ContactRules.email),
          ),
        ),
        _Labelled(
          label: 'الرسالة',
          child: TextFormField(
            controller: _message,
            minLines: 5,
            maxLines: 10,
            maxLength: ContactRules.maxMessage,
            validator: _validator(ContactField.message, ContactRules.message),
          ),
        ),
        const SizedBox(height: Space.s),
        FilledButton(
          onPressed: _sending ? null : () => unawaited(_send()),
          child: Text(_sending ? 'جارٍ الإرسال...' : 'إرسال'),
        ),
        const SizedBox(height: Space.m),
        Text(
          'نستخدم بياناتك للرد على رسالتك فقط.',
          textAlign: TextAlign.center,
          style: context.type.labelSmall,
        ),
      ],
    ),
  );
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.l),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: context.type.bodyMedium),
          const SizedBox(height: Space.s),
          child,
        ],
      ),
    ),
  );
}

class _Result extends StatelessWidget {
  const _Result({
    required this.icon,
    required this.text,
    required this.onClose,
  });

  final IconData icon;
  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: EmptyState(
      icon: icon,
      text: text,
      actionLabel: S.close,
      onAction: onClose,
    ),
  );
}
