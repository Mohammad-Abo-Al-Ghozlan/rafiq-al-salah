import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../after_salah/after_salah_screen.dart';
import '../prayer_times/domain/prayer.dart';
import 'lantern_providers.dart';

/// A fanous with one pane of glass for each prayer. A pane lights up when the
/// adhkar after that prayer are finished. It never marks a pane as missed.
class LanternCard extends ConsumerWidget {
  const LanternCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lit = ref.watch(litPrayersProvider).value ?? const <Prayer>{};
    final total = Prayer.obligatory.length;
    final count = 'أضأت ${lit.length} من $total';
    final message = lit.length == total
        ? 'اكتمل نور فانوسك اليوم، تقبّل الله'
        : 'أكمل أذكار ما بعد الصلاة لتضيء نافذة';
    void open() => Navigator.of(context).push(AfterSalahScreen.route());

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: open,
      label: 'فانوس اليوم. $count. $message',
      child: AppCard(
        onTap: open,
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: lit.length / total),
              duration: Motion.of(context) * 4,
              curve: Motion.curve,
              builder: (context, glow, _) => CustomPaint(
                size: const Size(88, 132),
                painter: _LanternPainter(
                  panes: [
                    for (final prayer in Prayer.obligatory)
                      lit.contains(prayer),
                  ],
                  glow: glow,
                  frame: context.colors.accent,
                  unlit: context.colors.raised,
                ),
              ),
            ),
            const SizedBox(width: Space.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('فانوس اليوم', style: context.type.titleMedium),
                  Text(
                    count,
                    style: context.type.bodyMedium?.copyWith(
                      color: context.colors.accent,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(message, style: context.type.bodySmall),
                  const SizedBox(height: Space.s),
                  Wrap(
                    spacing: Space.s,
                    children: [
                      for (final prayer in Prayer.obligatory)
                        Text(
                          S.prayer(prayer),
                          style: context.type.labelSmall?.copyWith(
                            color: lit.contains(prayer)
                                ? context.colors.accent
                                : null,
                            fontWeight: lit.contains(prayer)
                                ? FontWeight.w600
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter({
    required this.panes,
    required this.glow,
    required this.frame,
    required this.unlit,
  });

  /// In prayer order. The first one is drawn on the right, as Arabic reads.
  final List<bool> panes;
  final double glow;
  final Color frame;
  final Color unlit;

  /// The same warm light in both themes: the dawn accent is too brown to glow.
  static final Color _light = AppColors.night.accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centre = Offset(w / 2, h * 0.57);

    if (glow > 0) {
      final halo = Rect.fromCircle(center: centre, radius: w * 0.72);
      canvas.drawCircle(
        centre,
        w * 0.72,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _light.withValues(alpha: 0.45 * glow),
              _light.withValues(alpha: 0),
            ],
          ).createShader(halo),
      );
    }

    final line = Paint()
      ..color = frame
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = frame;

    // Hanging ring and domed cap.
    canvas.drawCircle(Offset(w / 2, h * 0.07), h * 0.05, line);
    final cap = Path()
      ..moveTo(w * 0.24, h * 0.3)
      ..quadraticBezierTo(w * 0.28, h * 0.15, w / 2, h * 0.12)
      ..quadraticBezierTo(w * 0.72, h * 0.15, w * 0.76, h * 0.3)
      ..close();
    canvas.drawPath(cap, solid);

    // Glass body, wider in the middle, cut into one pane per prayer.
    final body = Path()
      ..moveTo(w * 0.28, h * 0.31)
      ..lineTo(w * 0.72, h * 0.31)
      ..lineTo(w * 0.86, h * 0.57)
      ..lineTo(w * 0.68, h * 0.83)
      ..lineTo(w * 0.32, h * 0.83)
      ..lineTo(w * 0.14, h * 0.57)
      ..close();
    final paneWidth = w * 0.72 / panes.length;
    canvas
      ..save()
      ..clipPath(body);
    for (var i = 0; i < panes.length; i++) {
      final left = w * 0.14 + paneWidth * (panes.length - 1 - i);
      final pane = Rect.fromLTWH(left, h * 0.31, paneWidth, h * 0.52);
      canvas
        ..drawRect(pane, Paint()..color = panes[i] ? _light : unlit)
        ..drawRect(pane, line..strokeWidth = 1);
    }
    canvas
      ..restore()
      ..drawPath(body, line..strokeWidth = 2);

    // Base and feet.
    canvas.drawRRect(
      RRect.fromLTRBR(
        w * 0.26,
        h * 0.84,
        w * 0.74,
        h * 0.9,
        const Radius.circular(3),
      ),
      solid,
    );
    canvas
      ..drawLine(Offset(w * 0.32, h * 0.9), Offset(w * 0.26, h * 0.98), line)
      ..drawLine(Offset(w * 0.68, h * 0.9), Offset(w * 0.74, h * 0.98), line);

    // Sparks once every pane is lit.
    if (panes.every((lit) => lit)) {
      for (final spark in [
        Offset(w * 0.08, h * 0.3),
        Offset(w * 0.93, h * 0.34),
        Offset(w * 0.06, h * 0.8),
        Offset(w * 0.92, h * 0.76),
      ]) {
        const arm = 4.0;
        for (var turn = 0; turn < 4; turn++) {
          final angle = turn * math.pi / 2;
          canvas.drawLine(
            spark,
            spark + Offset(math.cos(angle), math.sin(angle)) * arm,
            line..strokeWidth = 1.5,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LanternPainter old) =>
      old.glow != glow ||
      old.frame != frame ||
      old.unlit != unlit ||
      old.panes.join() != panes.join();
}
