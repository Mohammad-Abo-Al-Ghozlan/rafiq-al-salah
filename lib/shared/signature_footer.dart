import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/config.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import 'widgets.dart';

/// The developer's signature under a Ramadan garland. The garland swings once
/// when it appears and again on tap, unless the phone asks to reduce motion.
class SignatureFooter extends ConsumerStatefulWidget {
  const SignatureFooter({super.key});

  @override
  ConsumerState<SignatureFooter> createState() => _SignatureFooterState();
}

class _SignatureFooterState extends ConsumerState<SignatureFooter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _started = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_still) unawaited(_swing.forward());
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  void _tap() {
    unawaited(HapticFeedback.lightImpact());
    if (!_still) unawaited(_swing.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final year = ref.watch(todayProvider.select((today) => today.year));
    final colors = context.colors;
    final signature = '© $year ${AppConfig.developerName}';

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'صُنع بإتقان. $signature',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.only(top: Space.xl, bottom: Space.m),
          child: AnimatedBuilder(
            animation: _swing,
            builder: (context, _) {
              final t = _swing.value;
              return Column(
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, 56),
                    painter: _GarlandPainter(
                      angle: math.sin(t * math.pi * 6) * (1 - t) * 0.35,
                      string: colors.muted,
                      charm: colors.accent,
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Text('صُنع بإتقان', style: context.type.labelSmall),
                  // A band of light crosses the name while the garland swings.
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [colors.accent, colors.text, colors.accent],
                      stops: const [0.35, 0.5, 0.65],
                      transform: _Slide(t * 2 - 1),
                    ).createShader(bounds),
                    child: LtrText(signature, style: context.type.titleMedium),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.fraction);

  final double fraction;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * fraction, 0, 0);
}

class _GarlandPainter extends CustomPainter {
  const _GarlandPainter({
    required this.angle,
    required this.string,
    required this.charm,
  });

  final double angle;
  final Color string;
  final Color charm;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rope = Path()
      ..moveTo(0, 2)
      ..quadraticBezierTo(w / 2, 30, w, 2);
    canvas.drawPath(
      rope,
      Paint()
        ..color = string.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    const count = 7;
    for (var i = 1; i <= count; i++) {
      final at = i / (count + 1);
      // The point on the rope's curve where this charm is tied.
      final anchor = Offset(w * at, 2 + 56 * at * (1 - at));
      final middle = i == (count + 1) ~/ 2;
      final drop = middle ? 20.0 : (i.isEven ? 16.0 : 9.0);
      final paint = Paint()..color = charm;

      canvas
        ..save()
        ..translate(anchor.dx, anchor.dy)
        ..rotate(angle * (i.isEven ? 1 : -0.7))
        ..drawLine(
          Offset.zero,
          Offset(0, drop),
          Paint()
            ..color = string.withValues(alpha: 0.6)
            ..strokeWidth = 1,
        )
        ..drawPath(
          middle ? _crescent(Offset(0, drop + 7), 8) : _star(Offset(0, drop), 5),
          paint,
        )
        ..restore();
    }
  }

  Path _crescent(Offset centre, double r) => Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
    Path()..addOval(
      Rect.fromCircle(center: centre + Offset(r * 0.5, -r * 0.3), radius: r),
    ),
  );

  Path _star(Offset centre, double r) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final a = i * math.pi / 8 - math.pi / 2;
      final point = centre + Offset(math.cos(a), math.sin(a)) * radius;
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_GarlandPainter old) =>
      old.angle != angle || old.string != string || old.charm != charm;
}
