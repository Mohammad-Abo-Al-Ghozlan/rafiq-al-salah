import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../core/dates.dart';

/// `5:17`, as on a printed prayer timetable.
String formatTime(DateTime local) {
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  return '$hour:${two(local.minute)}';
}

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(Space.l),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.colors.surface,
    borderRadius: AppRadius.card,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Digits that keep their left-to-right order inside Arabic text.
class LtrText extends StatelessWidget {
  const LtrText(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textDirection: TextDirection.ltr,
    maxLines: 1,
    style: (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

class DuaText extends StatelessWidget {
  const DuaText(this.text, {required this.size, this.align, super.key});

  final String text;
  final double size;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(
      fontFamily: AppTheme.duaFont,
      fontSize: size,
      height: 2,
      color: context.colors.text,
    ),
  );
}

/// Where a religious text comes from, written under the text itself.
class SourceLine extends StatelessWidget {
  const SourceLine(
    this.source, {
    required this.style,
    this.url,
    this.centered = false,
    super.key,
  });

  final String source;
  final String? url;
  final TextStyle? style;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : null;
    final link = url;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(source, textAlign: align, style: style),
        if (link != null)
          Text(
            link,
            textDirection: TextDirection.ltr,
            textAlign: align,
            style: style,
          ),
      ],
    );
  }
}

/// A short message with an optional action, for permissions and hints.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return AppCard(
      color: context.colors.raised,
      child: Row(
        children: [
          Icon(icon, color: context.colors.accent),
          const SizedBox(width: Space.m),
          Expanded(child: Text(text, style: context.type.bodyMedium)),
          if (label != null) TextButton(onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// A load failure with a retry button.
  const EmptyState.error({
    required this.icon,
    required VoidCallback onRetry,
    super.key,
  }) : text = S.loadError,
       actionLabel = S.retry,
       onAction = onRetry;

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: context.colors.muted),
            const SizedBox(height: Space.l),
            Text(
              text,
              textAlign: TextAlign.center,
              style: context.type.bodyLarge,
            ),
            if (label != null) ...[
              const SizedBox(height: Space.xl),
              FilledButton(onPressed: onAction, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}

/// One option in a horizontal filter row or a choice group.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : colors.raised,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: Space.s,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: context.type.bodyMedium?.copyWith(
                    color: selected ? colors.onPrimary : colors.text,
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

/// Lets the user pick one value. Returns null when dismissed.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T? selected,
  required String Function(T) label,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.7,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: Text(title, style: context.type.titleMedium),
        ),
        const SizedBox(height: Space.s),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: Space.xl),
            children: [
              for (final option in options)
                ListTile(
                  title: Text(label(option)),
                  selected: option == selected,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.xl,
                  ),
                  onTap: () => Navigator.of(context).pop(option),
                ),
            ],
          ),
        ),
      ],
    ),
  ),
);

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
