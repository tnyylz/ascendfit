import 'package:ascendfit/domain/models/enum_parsing.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tryEnumByName', () {
    test('returns matching enum value', () {
      expect(
        tryEnumByName(Equipment.values, 'dumbbell'),
        Equipment.dumbbell,
      );
    });

    test('returns null for null, empty, or unknown name', () {
      expect(tryEnumByName(Equipment.values, null), isNull);
      expect(tryEnumByName(Equipment.values, ''), isNull);
      expect(tryEnumByName(Equipment.values, 'unknown_gear'), isNull);
    });
  });

  group('enumByNameOrDefault', () {
    test('returns matching enum value when present', () {
      expect(
        enumByNameOrDefault(
          Equipment.values,
          'barbell',
          Equipment.bodyweight,
        ),
        Equipment.barbell,
      );
    });

    test('returns fallback for null, empty, or unknown name', () {
      expect(
        enumByNameOrDefault(Equipment.values, null, Equipment.bodyweight),
        Equipment.bodyweight,
      );
      expect(
        enumByNameOrDefault(Equipment.values, '', Equipment.bodyweight),
        Equipment.bodyweight,
      );
      expect(
        enumByNameOrDefault(
          Equipment.values,
          'legacy_item',
          Equipment.bodyweight,
        ),
        Equipment.bodyweight,
      );
    });
  });
}
