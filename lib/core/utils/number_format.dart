/// 2800 -> "2.800" (Turkish thousands separator).
String formatThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

/// 76 -> "76", 76.5 -> "76,5" (Turkish decimal comma).
String formatDecimal(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1).replaceAll('.', ',');
}

/// 76 -> "76,0" (always one decimal, Turkish decimal comma).
String formatOneDecimal(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');
