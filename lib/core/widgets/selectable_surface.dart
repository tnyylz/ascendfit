import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/context_x.dart';

/// A tappable card used for single choice options (goal, physique).
/// Selected: tinted background with a 2 px primary border.
class SelectableSurface extends StatelessWidget {
  const SelectableSurface({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.minHeight,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    Widget content = Padding(padding: padding, child: child);
    if (minHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight!),
        child: content,
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
