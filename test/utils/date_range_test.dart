import 'package:abpos/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 3, 6);
  final ranges = {
    'all': DateRange.all,
    'one day': DateRange(start: day, end: day),
    'open end': DateRange(start: day),
    'open start': DateRange(end: day),
    'month': DateRange(start: DateTime(2026, 3, 1), end: DateTime(2026, 3, 31)),
  };
  const dates = [
    null,
    '',
    // Seed rows, rows of the app, and only a day.
    '2026-03-05 23:59:59',
    '2026-03-06 00:00:00',
    '2026-03-06T23:59:59.999',
    '2026-03-07T00:00:00.000',
    '2026-03-31',
    '2025-12-31 10:00:00',
    // Imported.
    '20260306',
    '6/3/2026T00:00:00.000',
    'yesterday, I think',
  ];

  for (final MapEntry(key: name, value: range) in ranges.entries) {
    test('the text filter agrees with contains: $name', () {
      final isInRange = range.toTextFilter();
      for (final date in dates) {
        expect(
          isInRange(date),
          range.contains(DateTime.tryParse(date ?? '')),
          reason: '$date',
        );
      }
    });
  }
}
