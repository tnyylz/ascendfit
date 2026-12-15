import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../theme/context_x.dart';

/// A card showing a value with minus / plus buttons.
/// Holding a button repeats the step.
class NumberStepperCard extends StatelessWidget {
  const NumberStepperCard({
    super.key,
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
    required this.decrementLabel,
    required this.incrementLabel,
    this.unit,
  });

  final String label;
  final String valueText;
  final String? unit;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final String decrementLabel;
  final String incrementLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(valueText, style: text.titleLarge?.tabular),
                    if (unit != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        unit!,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          _StepButton(
            icon: Icons.remove_rounded,
            semanticLabel: decrementLabel,
            onStep: onDecrement,
          ),
          const SizedBox(width: AppSpacing.sm),
          _StepButton(
            icon: Icons.add_rounded,
            semanticLabel: incrementLabel,
            onStep: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatefulWidget {
  const _StepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onStep,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onStep;

  @override
  State<_StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<_StepButton> {
  Timer? _timer;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _startRepeating() {
    widget.onStep();
    _timer = Timer.periodic(
      const Duration(milliseconds: 120),
      (_) => widget.onStep(),
    );
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: widget.onStep,
          onLongPress: _startRepeating,
          onHighlightChanged: (pressed) {
            if (!pressed) _stop();
          },
          child: SizedBox(
            width: AppSpacing.touch,
            height: AppSpacing.touch,
            child: Icon(widget.icon, size: 24, color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}
