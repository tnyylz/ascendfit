import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../theme/context_x.dart';
import '../utils/number_format.dart';

/// Donut chart of the macro split (by calories) with the daily kcal in the middle.
class MacroDonut extends StatelessWidget {
  const MacroDonut({
    super.key,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.size = 112,
  });

  final int kcal;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final colors = context.appColors;

    final proteinKcal = proteinG * 4;
    final carbsKcal = carbsG * 4;
    final fatKcal = fatG * 9;
    final total = proteinKcal + carbsKcal + fatKcal;
    final fractions = total == 0
        ? <double>[0, 0, 0]
        : <double>[proteinKcal / total, carbsKcal / total, fatKcal / total];

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(
              fractions: fractions,
              colors: [colors.protein, colors.carbs, colors.fat],
              trackColor: scheme.outlineVariant,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatThousands(kcal), style: text.titleMedium?.tabular),
              Text(
                AppStrings.kcal,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.fractions,
    required this.colors,
    required this.trackColor,
  });

  final List<double> fractions;
  final List<Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Design: 112 box, radius 46, stroke 11
    final scale = size.width / 112;
    final strokeWidth = 11 * scale;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: 46 * scale,
    );

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);

    var start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final sweep = 2 * math.pi * fractions[i];
      if (sweep <= 0) continue;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.fractions != fractions ||
      oldDelegate.colors != colors ||
      oldDelegate.trackColor != trackColor;
}

/// One legend row: colored dot, label and grams.
class MacroLegendRow extends StatelessWidget {
  const MacroLegendRow({
    super.key,
    required this.color,
    required this.label,
    required this.grams,
  });

  final Color color;
  final String label;
  final int grams;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    return Row(
      children: [
        Container(
          width: AppSpacing.sm,
          height: AppSpacing.sm,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Text('$grams ${AppStrings.gram}', style: text.labelMedium?.tabular),
      ],
    );
  }
}
