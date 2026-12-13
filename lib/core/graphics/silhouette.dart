import 'package:material_ui/material_ui.dart';

import 'svg_path.dart';

enum SilhouetteKind { athletic, classic, strong, lean, hourglass, general }

/// Neutral line-art body silhouettes (viewBox 44 x 52), ported from the design.
class SilhouettePainter extends CustomPainter {
  SilhouettePainter({
    required this.kind,
    required this.color,
    this.strokeWidth = 1.6,
  });

  final SilhouetteKind kind;
  final Color color;
  final double strokeWidth;

  static const _torso = <SilhouetteKind, String>{
    SilhouetteKind.athletic:
        'M12 17 C15 15, 29 15, 32 17 L29 31 C28 33, 16 33, 15 31 Z',
    SilhouetteKind.classic:
        'M9 17 C14 14.5, 30 14.5, 35 17 L28 31 C27 33, 17 33, 16 31 Z',
    SilhouetteKind.strong:
        'M8 17 C13 14, 31 14, 36 17 L32 32 C30 34, 14 34, 12 32 Z',
    SilhouetteKind.lean:
        'M14 17 C17 15.5, 27 15.5, 30 17 L28 31 C27 33, 17 33, 16 31 Z',
    SilhouetteKind.hourglass:
        'M12 17 C16 15, 28 15, 32 17 L26 24 L31 32 C29 34, 15 34, 13 32 L18 24 Z',
    SilhouetteKind.general: 'M14 17 L30 17 L29 32 L15 32 Z',
  };

  static const _legs = <SilhouetteKind, String>{
    SilhouetteKind.athletic: 'M17 32 L15 47 M27 32 L29 47',
    SilhouetteKind.classic: 'M17 32 L15 47 M27 32 L29 47',
    SilhouetteKind.strong: 'M16 33 L14 47 M28 33 L30 47',
    SilhouetteKind.lean: 'M18 32 L17 47 M26 32 L27 47',
    SilhouetteKind.hourglass: 'M17 33 L16 47 M27 33 L28 47',
    SilhouetteKind.general: 'M18 32 L18 47 M26 32 L26 47',
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44, size.height / 52);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(22, 8), 4.5, paint);
    canvas.drawPath(parseSvgPath(_torso[kind]!), paint);
    canvas.drawPath(parseSvgPath(_legs[kind]!), paint);
  }

  @override
  bool shouldRepaint(SilhouettePainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

class Silhouette extends StatelessWidget {
  const Silhouette({
    super.key,
    required this.kind,
    required this.color,
    this.strokeWidth = 1.6,
  });

  final SilhouetteKind kind;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 52,
      child: CustomPaint(
        painter: SilhouettePainter(
          kind: kind,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}
