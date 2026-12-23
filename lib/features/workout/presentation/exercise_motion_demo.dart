import 'dart:math' as math;

import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/training/exercise_catalog.dart';
import 'package:material_ui/material_ui.dart';

enum MotionPattern {
  pushHorizontal,
  pushVertical,
  pullHorizontal,
  pullVertical,
  squat,
  hinge,
  curl,
  extension,
  raise,
  core,
}

MotionPattern motionPatternFor(String exerciseId) {
  final id = exerciseId.toLowerCase();
  if (id.contains('overhead') || id.contains('shoulder_press')) {
    return MotionPattern.pushVertical;
  }
  if (id.contains('bench') || id.contains('push_up') || id.contains('fly') || id.contains('chest')) {
    return MotionPattern.pushHorizontal;
  }
  if (id.contains('pull_up') || id.contains('pulldown') || id.contains('chin')) {
    return MotionPattern.pullVertical;
  }
  if (id.contains('row') || id.contains('face_pull')) {
    return MotionPattern.pullHorizontal;
  }
  if (id.contains('squat') || id.contains('lunge') || id.contains('leg_press') || id.contains('calf')) {
    return MotionPattern.squat;
  }
  if (id.contains('deadlift') || id.contains('rdl') || id.contains('hip_thrust') || id.contains('leg_curl')) {
    return MotionPattern.hinge;
  }
  if (id.contains('curl')) {
    return MotionPattern.curl;
  }
  if (id.contains('tricep') || id.contains('pushdown') || id.contains('extension') || id.contains('dip')) {
    return MotionPattern.extension;
  }
  if (id.contains('raise') || id.contains('delt')) {
    return MotionPattern.raise;
  }
  if (id.contains('plank') || id.contains('crunch') || id.contains('ab')) {
    return MotionPattern.core;
  }

  final muscle = ExerciseCatalog.byId[exerciseId]?.primary;
  return switch (muscle) {
    MuscleGroup.chest => MotionPattern.pushHorizontal,
    MuscleGroup.shoulders => MotionPattern.pushVertical,
    MuscleGroup.sideDelts || MuscleGroup.rearDelts => MotionPattern.raise,
    MuscleGroup.back => MotionPattern.pullHorizontal,
    MuscleGroup.biceps => MotionPattern.curl,
    MuscleGroup.triceps => MotionPattern.extension,
    MuscleGroup.quads || MuscleGroup.calves => MotionPattern.squat,
    MuscleGroup.hamstrings || MuscleGroup.glutes => MotionPattern.hinge,
    MuscleGroup.abs || null => MotionPattern.core,
  };
}

/// Lightweight procedural vector animation showing the movement pattern of an
/// exercise completely offline, without external video/GIF assets.
class ExerciseMotionDemo extends StatefulWidget {
  const ExerciseMotionDemo({
    super.key,
    required this.exerciseId,
    this.height = 148,
  });

  final String exerciseId;
  final double height;

  @override
  State<ExerciseMotionDemo> createState() => _ExerciseMotionDemoState();
}

class _ExerciseMotionDemoState extends State<ExerciseMotionDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final pattern = motionPatternFor(widget.exerciseId);

    return Container(
      height: widget.height,
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_controller.value);
          final isEccentric = _controller.status == AnimationStatus.reverse;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MotionPainter(
                    pattern: pattern,
                    t: t,
                    primary: scheme.primary,
                    body: scheme.onSurface,
                    muted: scheme.outlineVariant,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    isEccentric ? 'Kontrollü iniş' : 'Kasılma',
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MotionPainter extends CustomPainter {
  const _MotionPainter({
    required this.pattern,
    required this.t,
    required this.primary,
    required this.body,
    required this.muted,
  });

  final MotionPattern pattern;
  final double t;
  final Color primary;
  final Color body;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;

    final floorPaint = Paint()
      ..color = muted
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final bodyPaint = Paint()
      ..color = body
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final accentPaint = Paint()
      ..color = primary
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final headFill = Paint()..color = body;

    // Ground reference line
    final groundY = size.height - 16;
    canvas.drawLine(
      Offset(cx - 56, groundY),
      Offset(cx + 56, groundY),
      floorPaint,
    );

    void drawStick({
      required Offset head,
      required Offset shoulder,
      required Offset hip,
      required Offset knee,
      required Offset foot,
      required Offset elbow,
      required Offset hand,
      bool drawBar = true,
    }) {
      canvas.drawCircle(head, 7.5, headFill);
      canvas.drawLine(shoulder, hip, bodyPaint);
      canvas.drawLine(hip, knee, bodyPaint);
      canvas.drawLine(knee, foot, bodyPaint);
      canvas.drawLine(shoulder, elbow, bodyPaint);
      canvas.drawLine(elbow, hand, bodyPaint);
      if (drawBar) {
        canvas.drawLine(
          Offset(hand.dx - 12, hand.dy),
          Offset(hand.dx + 12, hand.dy),
          accentPaint,
        );
      } else {
        canvas.drawCircle(hand, 4.5, accentPaint);
      }
    }

    switch (pattern) {
      case MotionPattern.pushHorizontal:
        // Supine bench press silhouette
        final benchY = groundY - 22;
        canvas.drawLine(
          Offset(cx - 38, benchY + 4),
          Offset(cx + 34, benchY + 4),
          floorPaint,
        );
        final shoulder = Offset(cx - 12, benchY);
        final hip = Offset(cx + 18, benchY);
        final head = Offset(cx - 26, benchY - 2);
        final knee = Offset(cx + 34, benchY + 10);
        final foot = Offset(cx + 36, groundY);
        final handY = benchY - 12 - 28 * t;
        final hand = Offset(cx - 10, handY);
        final elbow = Offset(cx - 2, benchY - 6 - 10 * t);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: knee,
          foot: foot,
          elbow: elbow,
          hand: hand,
        );
        break;

      case MotionPattern.pushVertical:
        final hip = Offset(cx, groundY - 38);
        final shoulder = Offset(cx, groundY - 68);
        final head = Offset(cx, groundY - 82);
        final hand = Offset(cx + 10, groundY - 70 - 30 * t);
        final elbow = Offset(cx + 18, groundY - 56 - 18 * t);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: Offset(cx - 4, groundY - 18),
          foot: Offset(cx - 4, groundY),
          elbow: elbow,
          hand: hand,
        );
        break;

      case MotionPattern.pullHorizontal:
        final hip = Offset(cx - 10, groundY - 36);
        final shoulder = Offset(cx + 14, groundY - 56);
        final head = Offset(cx + 24, groundY - 64);
        final hand = Offset(cx + 24 - 18 * t, groundY - 30 - 16 * t);
        final elbow = Offset(cx + 8 - 14 * t, groundY - 46 - 10 * t);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: Offset(cx - 6, groundY - 18),
          foot: Offset(cx - 8, groundY),
          elbow: elbow,
          hand: hand,
        );
        break;

      case MotionPattern.pullVertical:
        final barY = 18.0;
        canvas.drawLine(
          Offset(cx - 32, barY),
          Offset(cx + 32, barY),
          accentPaint,
        );
        final lift = 22.0 * t;
        final shoulder = Offset(cx, groundY - 58 - lift);
        final head = Offset(cx, groundY - 72 - lift);
        final hip = Offset(cx, groundY - 28 - lift);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: Offset(cx + 4, groundY - 12 - lift * 0.6),
          foot: Offset(cx + 6, groundY - 2 - lift * 0.6),
          elbow: Offset(cx + 16, barY + 26 - lift * 0.4),
          hand: Offset(cx + 12, barY),
          drawBar: false,
        );
        break;

      case MotionPattern.squat:
        final drop = 24.0 * t;
        final hip = Offset(cx - 12 * t, groundY - 40 + drop);
        final knee = Offset(cx + 14 * t, groundY - 20 + drop * 0.2);
        final foot = Offset(cx, groundY);
        final shoulder = Offset(cx + 6 * t, groundY - 72 + drop);
        final head = Offset(cx + 8 * t, groundY - 86 + drop);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: knee,
          foot: foot,
          elbow: Offset(shoulder.dx - 10, shoulder.dy + 12),
          hand: Offset(shoulder.dx - 4, shoulder.dy - 2),
        );
        break;

      case MotionPattern.hinge:
        final lean = t;
        final hip = Offset(cx - 12 * lean, groundY - 40 + 4 * lean);
        final shoulder = Offset(cx + 28 * lean, groundY - 72 + 26 * lean);
        final head = Offset(shoulder.dx + 8 * lean, shoulder.dy - 12 + 4 * lean);
        final hand = Offset(shoulder.dx + 4, shoulder.dy + 26 - 10 * lean);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: Offset(cx + 4 * lean, groundY - 20),
          foot: Offset(cx, groundY),
          elbow: Offset((shoulder.dx + hand.dx) / 2, (shoulder.dy + hand.dy) / 2),
          hand: hand,
        );
        break;

      case MotionPattern.curl:
        final shoulder = Offset(cx, groundY - 68);
        final elbow = Offset(cx + 4, groundY - 46);
        final angle = -math.pi * 0.45 + math.pi * 0.72 * t;
        final hand = Offset(
          elbow.dx + 22 * math.cos(angle),
          elbow.dy - 22 * math.sin(angle),
        );
        drawStick(
          head: Offset(cx, groundY - 82),
          shoulder: shoulder,
          hip: Offset(cx, groundY - 38),
          knee: Offset(cx, groundY - 19),
          foot: Offset(cx, groundY),
          elbow: elbow,
          hand: hand,
          drawBar: false,
        );
        break;

      case MotionPattern.extension:
        final shoulder = Offset(cx, groundY - 68);
        final elbow = Offset(cx + 10, groundY - 54);
        final hand = Offset(cx + 12, groundY - 54 + 26 * t);
        drawStick(
          head: Offset(cx, groundY - 82),
          shoulder: shoulder,
          hip: Offset(cx, groundY - 38),
          knee: Offset(cx, groundY - 19),
          foot: Offset(cx, groundY),
          elbow: elbow,
          hand: hand,
          drawBar: false,
        );
        break;

      case MotionPattern.raise:
        final shoulder = Offset(cx, groundY - 68);
        final angle = math.pi * 0.48 * (1 - t);
        final hand = Offset(
          shoulder.dx + 32 * math.cos(angle),
          shoulder.dy + 32 * math.sin(angle),
        );
        final elbow = Offset(
          (shoulder.dx + hand.dx) / 2,
          (shoulder.dy + hand.dy) / 2,
        );
        drawStick(
          head: Offset(cx, groundY - 82),
          shoulder: shoulder,
          hip: Offset(cx, groundY - 38),
          knee: Offset(cx, groundY - 19),
          foot: Offset(cx, groundY),
          elbow: elbow,
          hand: hand,
          drawBar: false,
        );
        break;

      case MotionPattern.core:
        // Crunch / plank motion
        final shoulder = Offset(cx - 12 + 12 * t, groundY - 12 - 22 * t);
        final head = Offset(shoulder.dx - 10, shoulder.dy - 10);
        final hip = Offset(cx + 12, groundY - 6);
        final knee = Offset(cx + 28, groundY - 22);
        final foot = Offset(cx + 40, groundY);
        drawStick(
          head: head,
          shoulder: shoulder,
          hip: hip,
          knee: knee,
          foot: foot,
          elbow: Offset(shoulder.dx - 4, shoulder.dy - 6),
          hand: Offset(head.dx + 2, head.dy + 2),
          drawBar: false,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MotionPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.pattern != pattern ||
        oldDelegate.primary != primary ||
        oldDelegate.body != body;
  }
}
