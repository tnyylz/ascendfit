import 'package:ascendfit/core/utils/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatThousands', () {
    test('uses a dot as the thousands separator', () {
      expect(formatThousands(2800), '2.800');
      expect(formatThousands(1640), '1.640');
      expect(formatThousands(1234567), '1.234.567');
    });

    test('leaves small numbers alone', () {
      expect(formatThousands(0), '0');
      expect(formatThousands(999), '999');
    });

    test('handles negative numbers', () {
      expect(formatThousands(-2800), '-2.800');
    });
  });

  group('formatDecimal', () {
    test('drops the decimal part for whole numbers', () {
      expect(formatDecimal(76), '76');
      expect(formatDecimal(178.0), '178');
    });

    test('uses a decimal comma', () {
      expect(formatDecimal(76.5), '76,5');
    });
  });
}
