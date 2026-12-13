import 'package:material_ui/material_ui.dart';

import '../theme/context_x.dart';
import 'svg_path.dart';

/// Abstract "ascending trajectory" illustration for the welcome screen
/// (viewBox 260 x 220), ported from the design.
class WelcomeIllustrationPainter extends CustomPainter {
  WelcomeIllustrationPainter({
    required this.gridColor,
    required this.curveColor,
    required this.figureColor,
    required this.nodeFill,
    required this.accentColor,
  });

  final Color gridColor;
  final Color curveColor;
  final Color figureColor;
  final Color nodeFill;
  final Color accentColor;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _dashedCircle(Canvas canvas, Offset center, double radius, Paint paint) {
    final circle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    for (final metric in circle.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 10; // 4 dash + 6 gap
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 260, size.height / 220);

    const center = Offset(130, 116);
    _dashedCircle(canvas, center, 84, _stroke(gridColor, 1.5));
    canvas.drawCircle(center, 56, _stroke(gridColor, 1.5));

    canvas.drawPath(
      parseSvgPath(
        'M36 168 C78 164, 102 128, 134 108 C164 89, 186 64, 224 44',
      ),
      _stroke(curveColor, 2.5),
    );

    final figure = _stroke(figureColor, 2);
    canvas.drawCircle(const Offset(130, 68), 11, figure);
    canvas.drawPath(
      parseSvgPath(
        'M104 94 C112 88, 148 88, 156 94 L148 134 C146 140, 114 140, 112 134 Z',
      ),
      figure,
    );
    canvas.drawPath(
      parseSvgPath('M116 138 L112 174 M144 138 L148 174'),
      figure,
    );

    final fill = Paint()..color = nodeFill;
    canvas.drawCircle(const Offset(76, 153), 4, fill);
    canvas.drawCircle(const Offset(76, 153), 4, _stroke(curveColor, 2));
    canvas.drawCircle(const Offset(176, 79), 4, fill);
    canvas.drawCircle(const Offset(176, 79), 4, _stroke(accentColor, 2));
    canvas.drawCircle(const Offset(224, 44), 5, Paint()..color = curveColor);
  }

  @override
  bool shouldRepaint(WelcomeIllustrationPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor ||
      oldDelegate.curveColor != curveColor ||
      oldDelegate.figureColor != figureColor ||
      oldDelegate.nodeFill != nodeFill ||
      oldDelegate.accentColor != accentColor;
}

class WelcomeIllustration extends StatelessWidget {
  const WelcomeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: AspectRatio(
          aspectRatio: 260 / 220,
          child: CustomPaint(
            painter: WelcomeIllustrationPainter(
              gridColor: scheme.outlineVariant,
              curveColor: scheme.primary,
              figureColor: scheme.onSurface,
              nodeFill: scheme.surface,
              accentColor: scheme.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
