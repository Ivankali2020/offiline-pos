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
      DateRangePreset.custom => const DateRange(preset: DateRangePreset.custom),
    };
  }

  /// "Today" chosen yesterday means today, also when the app stayed open.
  DateRange get upToDate => switch (preset) {
    null || DateRangePreset.custom => this,
    final preset => DateRange.of(preset),
  };

  bool get isActive => start != null || end != null;

  /// The period to compare with. While a period is still running, only the same
  /// number of days counts, so the first week of a month is not compared with a
  /// whole month. Null when a side is open.
  DateRange? get previous {
    final start = this.start, end = this.end;
    if (start == null || end == null) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = end.isAfter(today) && !start.isAfter(today) ? today : end;

    if (preset == DateRangePreset.thisMonth) {
      final lastOfMonth = DateTime(start.year, start.month, 0);
      return DateRange(
        start: DateTime(lastOfMonth.year, lastOfMonth.month, 1),
        end: DateTime(
          lastOfMonth.year,
          lastOfMonth.month,
          last.day > lastOfMonth.day ? lastOfMonth.day : last.day,
        ),
      );
    }

    final days = preset == DateRangePreset.thisWeek ? 7 : dayCount(start, last);
    return DateRange(
      start: DateTime(start.year, start.month, start.day - days),
      end: DateTime(last.year, last.month, last.day - days),
    );
  }

  String get previousLabel => switch (preset) {
    DateRangePreset.today => 'yesterday'.tr,
    DateRangePreset.thisWeek => 'last_week'.tr,
    DateRangePreset.thisMonth => 'last_month'.tr,
    _ => 'previous_period'.tr,
  };

  /// Days from [start] to [end], both included.
  static int dayCount(DateTime start, DateTime end) =>
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;

  bool contains(DateTime? date) {
    if (!isActive) return true;
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    if (start != null && day.isBefore(start!)) return false;
    if (end != null && day.isAfter(end!)) return false;
    return true;
  }

  /// Like [contains], for the `created_at` texts of a list. It compares the days
  /// as text, because parsing thousands of dates would block the screen.
  bool Function(String? date) toTextFilter() {
    if (!isActive) return (_) => true;
    final first = start == null ? null : formatDateInput(start!);
    final last = end == null ? null : formatDateInput(end!);

    return (date) {
      if (date == null) return false;
      // An imported date can be any text.
      final isDay = date.length >= 10 && date[4] == '-' && date[7] == '-';
      if (!isDay) return contains(DateTime.tryParse(date));

      final day = date.substring(0, 10);
      return (first == null || day.compareTo(first) >= 0) &&
          (last == null || day.compareTo(last) <= 0);
    };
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
