import 'dart:math' as math;

import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

/// A number of the dashboard that has a card and can be shown in the chart.
enum DashboardMetric {
  sales,
  profit,
  orders,
  expenses;

  double of(DashboardTotals totals) => switch (this) {
    sales => totals.sales,
    profit => totals.profit,
    orders => totals.orders,
    expenses => totals.expenses,
  };
}

enum DashboardBucketSize { hour, day, week, month }

/// One bar of the chart.
class DashboardBucket {
  const DashboardBucket({
    required this.start,
    required this.end,
    required this.size,
    required this.totals,
  });

  final DateTime start;

  /// The last day in this bar.
  final DateTime end;
  final DashboardBucketSize size;
  final DashboardTotals totals;
}

class DashboardController extends GetxController {
  final DashboardRepository _repository = DashboardRepository();

  /// Until the numbers of the period are here for the first time.
  final RxBool isLoading = true.obs;

  /// The same for the all-time totals.
  final RxBool isLoadingTotals = true.obs;

  // All-time totals.
  final RxInt totalOrders = 0.obs;
  final RxDouble totalSales = 0.0.obs;
  final RxDouble totalProfit = 0.0.obs;
  final RxDouble totalReturns = 0.0.obs;
  final RxDouble totalExpenses = 0.0.obs;
  final RxDouble totalCapital = 0.0.obs;
  final RxDouble totalAllExpenses = 0.0.obs;
  final RxInt productsInStock = 0.obs;
  final RxInt totalProducts = 0.obs;

  // The chosen period. The cards and the chart use the same numbers.
  final Rx<DateRange> range = DateRange.of(DateRangePreset.thisMonth).obs;
  final Rx<DashboardMetric> metric = DashboardMetric.sales.obs;
  final RxList<DashboardBucket> buckets = <DashboardBucket>[].obs;
  final Rx<DashboardTotals> totals = const DashboardTotals().obs;

  /// Null when there is nothing to compare with.
  final Rxn<DashboardTotals> previousTotals = Rxn<DashboardTotals>();
  final RxList<BestSeller> bestSellers = <BestSeller>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadMetrics();
  }

  double get actualProfit =>
      totalProfit.value - (totalExpenses.value + totalCapital.value);
  double get profitMinusExpenses => totalProfit.value - totalAllExpenses.value;

  Future<void> loadMetrics() async {
    try {
      // Home shows the period, so it goes first.
      await loadPeriod();
      await _loadTotals();
    } finally {
      isLoadingTotals.value = false;
    }
  }

  Future<void> _loadTotals() async {
    final results = await Future.wait<dynamic>([
      _repository.countOrders(),
      _repository.totalSales(),
      _repository.totalProfit(),
      _repository.totalExpenses(),
      _repository.itemsInStock(),
      _repository.countProducts(),
      _repository.totalCapital(),
      _repository.totalAllExpenses(),
      _repository.totalReturnAmount(),
    ]);

    totalOrders.value = results[0] as int;
    totalSales.value = results[1] as double;
    totalReturns.value = results[8] as double;
    totalProfit.value = (results[2] as double) - totalReturns.value;
    totalExpenses.value = results[3] as double;
    productsInStock.value = results[4] as int;
    totalProducts.value = results[5] as int;
    totalCapital.value = results[6] as double;
    totalAllExpenses.value = results[7] as double;
  }

  Future<void> loadPeriod() async {
    final current = range.value = range.value.upToDate;
    try {
      await _loadPeriod(current);
    } finally {
      // Otherwise a newer load is still busy.
      if (identical(current, range.value)) isLoading.value = false;
    }
  }

  Future<void> _loadPeriod(DateRange current) async {
    final start = current.start, end = current.end;
    final byHour = start != null && start == end;
    final before = current.previous;

    final time = await _repository.totalsByTime(start, end, byHour: byHour);
    final previous = before == null
        ? null
        : await _repository.totalsByTime(before.start, before.end);
    final best = await _repository.bestSellers(start, end);

    // The period changed while loading; the newer load has the right numbers.
    if (!identical(current, range.value)) return;
    totals.value = _sum(time.values);
    previousTotals.value = previous == null || previous.isEmpty
        ? null
        : _sum(previous.values);
    bestSellers.assignAll(best);
    buckets.assignAll(byHour ? _hours(start, time) : _days(current, time));
  }

  /// Clearing the filter goes back to this month.
  Future<void> applyRange(DateRange value) {
    range.value = value.isActive
        ? value
        : DateRange.of(DateRangePreset.thisMonth);
    return loadPeriod();
  }

  static DashboardTotals _sum(Iterable<DashboardTotals> values) =>
      values.fold(const DashboardTotals(), (sum, value) => sum + value);

  /// One bar per hour, at least from 8 to 20 o'clock.
  static List<DashboardBucket> _hours(
    DateTime day,
    Map<DateTime, DashboardTotals> time,
  ) {
    final hours = time.keys.map((key) => key.hour);
    final first = hours.fold(8, math.min);
    final last = hours.fold(20, math.max);
    return [
      for (var hour = first; hour <= last; hour++)
        DashboardBucket(
          start: DateTime(day.year, day.month, day.day, hour),
          end: day,
          size: DashboardBucketSize.hour,
          totals:
              time[DateTime(day.year, day.month, day.day, hour)] ??
              const DashboardTotals(),
        ),
    ];
  }

  /// One bar per day, week or month, also for days without a sale.
  static List<DashboardBucket> _days(
    DateRange range,
    Map<DateTime, DashboardTotals> time,
  ) {
    final days = time.keys.toList()..sort();
    final first = range.start ?? days.firstOrNull;
    final last = range.end ?? days.lastOrNull;
    if (first == null || last == null || last.isBefore(first)) return const [];

    final count = DateRange.dayCount(first, last);
    final size = count <= 31
        ? DashboardBucketSize.day
        : count <= 182
        ? DashboardBucketSize.week
        : DashboardBucketSize.month;

    final buckets = <DashboardBucket>[];
    var start = DateTime(first.year, first.month, first.day);
    while (!start.isAfter(last)) {
      final next = switch (size) {
        DashboardBucketSize.week => DateTime(
          start.year,
          start.month,
          start.day + 7,
        ),
        DashboardBucketSize.month => DateTime(start.year, start.month + 1, 1),
        _ => DateTime(start.year, start.month, start.day + 1),
      };
      final end = DateTime(next.year, next.month, next.day - 1);
      buckets.add(
        DashboardBucket(
          start: start,
          end: end.isAfter(last) ? last : end,
          size: size,
          totals: _sum([
            for (final MapEntry(key: day, value: totals) in time.entries)
              if (!day.isBefore(start) && day.isBefore(next)) totals,
          ]),
        ),
      );
      start = next;
    }
    return buckets;
  }
}
