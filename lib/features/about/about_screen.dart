import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/signature_footer.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const AboutScreen());

  /// Must say the same as the public privacy policy and the store forms.
  static const List<(String, String)> _sections = [
    (
      'مواقيت الصلاة',
      'تُحسب المواقيت على هاتفك بحسب موقعك وطريقة الحساب التي تختارها. '
          'قد تختلف دقائق قليلة عن توقيت مسجدك، ويمكنك تعديلها من الإعدادات.',
    ),
    (
      'موقعك',
      'نستخدم موقعك التقريبي على الهاتف فقط لحساب المواقيت، ولا نرسله إلى خوادمنا.',
    ),
    (
      'أدعيتك وإجاباتك',
      'تُحفظ أدعيتك وعدّاد الأذكار وإجابات الأسئلة على هاتفك، ولا نرسلها إلى خوادمنا.',
    ),
    (
      'رسائل التواصل',
      'عند إرسال نموذج التواصل نستلم اسمك وبريدك ورسالتك وإصدار التطبيق ونوع '
          'النظام، ونستخدمها للرد عليك. تُحذف الرسائل بعد 12 شهرًا.',
    ),
    (
      'تحديث المحتوى',
      'يتصل التطبيق بخادمنا لتنزيل تحديثات الأدعية والأسئلة وتاريخ رمضان.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(S.about)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(AppConfig.appName, style: context.type.headlineMedium),
            Text('الإصدار $version', style: context.type.bodySmall),
            for (final (title, body) in _sections) ...[
              const SizedBox(height: Space.xl),
              Semantics(
                header: true,
                child: Text(title, style: context.type.titleMedium),
              ),
              const SizedBox(height: Space.xs),
              Text(body, style: context.type.bodyLarge),
            ],
            const SizedBox(height: Space.xl),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: AppConfig.appName,
                  applicationVersion: version,
                ),
                child: const Text('تراخيص البرمجيات والخطوط'),
              ),
            ),
            const SignatureFooter(),
          ],
        ),
      ),
    );
  }
}
