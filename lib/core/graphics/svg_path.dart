import 'package:material_ui/material_ui.dart';

/// Tiny parser for SVG path data. Supports absolute M, L, C and Z commands,
/// which is all the design illustrations use.
Path parseSvgPath(String d) {
  final path = Path();
  final commands = RegExp(r'([MLCZ])([^MLCZ]*)');
  for (final match in commands.allMatches(d)) {
    final command = match.group(1)!;
    final numbers = match
        .group(2)!
        .split(RegExp(r'[\s,]+'))
        .where((s) => s.isNotEmpty)
        .map(double.parse)
        .toList();
    switch (command) {
      case 'M':
        for (var i = 0; i + 1 < numbers.length; i += 2) {
          if (i == 0) {
            path.moveTo(numbers[i], numbers[i + 1]);
          } else {
            path.lineTo(numbers[i], numbers[i + 1]);
          }
        }
      case 'L':
        for (var i = 0; i + 1 < numbers.length; i += 2) {
          path.lineTo(numbers[i], numbers[i + 1]);
        }
      case 'C':
        for (var i = 0; i + 5 < numbers.length; i += 6) {
          path.cubicTo(
            numbers[i],
            numbers[i + 1],
            numbers[i + 2],
            numbers[i + 3],
            numbers[i + 4],
            numbers[i + 5],
          );
        }
      case 'Z':
        path.close();
    }
  }
  return path;
}
