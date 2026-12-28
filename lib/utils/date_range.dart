import 'package:abpos/utils/formatters.dart';
import 'package:get/get.dart';

enum DateRangePreset { today, thisWeek, thisMonth, custom }

/// A date filter. Both ends are inclusive days; either may be open.
class DateRange {
  const DateRange({this.start, this.end, this.preset});

  static const all = DateRange();

  final DateTime? start;
  final DateTime? end;
  final DateRangePreset? preset;

  factory DateRange.of(DateRangePreset preset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return switch (preset) {
      DateRangePreset.today => DateRange(
        start: today,
        end: today,
        preset: preset,
      ),
      DateRangePreset.thisWeek => DateRange(
        start: DateTime(now.year, now.month, now.day - (now.weekday - 1)),
        end: DateTime(now.year, now.month, now.day - (now.weekday - 1) + 6),
        preset: preset,
      ),
      DateRangePreset.thisMonth => DateRange(
        start: DateTime(now.year, now.month, 1),
        end: DateTime(now.year, now.month + 1, 0),
        preset: preset,
      ),
      DateRangePreset.custom => const DateRange(
        preset: DateRangePreset.custom,
      ),
    };
  }

  bool get isActive => start != null || end != null;

  bool contains(DateTime? date) {
    if (!isActive) return true;
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    if (start != null && day.isBefore(start!)) return false;
    if (end != null && day.isAfter(end!)) return false;
    return true;
  }

  String get label {
    switch (preset) {
      case DateRangePreset.today:
        return 'today'.tr;
      case DateRangePreset.thisWeek:
        return 'this_week'.tr;
      case DateRangePreset.thisMonth:
        return 'this_month'.tr;
      case DateRangePreset.custom:
      case null:
        if (start != null && end != null) {
          return start == end
              ? formatDate(start!)
              : '${formatDate(start!)} - ${formatDate(end!)}';
        }
        if (start != null) {
          return 'from_date'.tr.replaceAll('@start', formatDate(start!));
        }
        if (end != null) {
          return 'until_date'.tr.replaceAll('@end', formatDate(end!));
        }
        return 'all_dates'.tr;
    }
  }
}
