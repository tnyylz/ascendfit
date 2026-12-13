import 'package:ascendfit/domain/training/week_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns one weekday per training day', () {
    for (var days = 2; days <= 6; days++) {
      final weekdays = weekdaysFor(days);
      expect(weekdays.length, days);
      expect(weekdays.toSet().length, days, reason: 'no duplicates');
      expect(weekdays, orderedEquals([...weekdays]..sort()));
      expect(weekdays.every((d) => d >= 0 && d <= 6), isTrue);
    }
  });

  test('4 days: Monday, Tuesday, Thursday, Friday', () {
    expect(weekdaysFor(4), [0, 1, 3, 4]);
  });

  test('rejects unsupported counts', () {
    expect(() => weekdaysFor(1), throwsArgumentError);
    expect(() => weekdaysFor(7), throwsArgumentError);
  });
}
