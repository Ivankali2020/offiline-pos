import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

class DashboardController extends GetxController {
  final DashboardRepository _repository = DashboardRepository();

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

  // Totals and trend of the days in [range].
  final Rx<DateRange> range = DateRange.of(DateRangePreset.thisMonth).obs;
  final RxDouble filteredSales = 0.0.obs;
  final RxDouble filteredProfit = 0.0.obs;
  final RxDouble filteredExpenses = 0.0.obs;
  final RxList<DashboardTrendPoint> orderTrendPoints =
      <DashboardTrendPoint>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadMetrics();
    loadInitialChartData();
  }

  double get actualProfit =>
      totalProfit.value - (totalExpenses.value + totalCapital.value);
  double get profitMinusExpenses => totalProfit.value - totalAllExpenses.value;

  /// The months picked by [loadInitialChartData] do not count as a filter.
  int get activeFilterCount => switch (range.value.preset) {
    null || DateRangePreset.thisMonth => 0,
    _ => 1,
  };

  Future<void> loadMetrics() async {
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

    await loadFilteredMetrics();
  }

  Future<void> loadFilteredMetrics() async {
    final current = range.value;
    final start = current.start ?? DateTime(2000);
    final end = current.end ?? DateTime(2100);

    final results = await Future.wait([
      _repository.totalSalesByDateRange(start, end),
      _repository.totalProfitByDateRange(start, end),
      _repository.totalExpensesByDateRange(start, end),
    ]);

    // The range changed while loading; the newer load has the right numbers.
    if (!identical(current, range.value)) return;
    filteredSales.value = results[0];
    filteredProfit.value = results[1];
    filteredExpenses.value = results[2];
  }

  Future<void> loadChartData() async {
    final current = range.value;
    final items = await _repository.orderTrend(
      startDate: current.start,
      endDate: current.end,
    );
    if (!identical(current, range.value)) return;
    orderTrendPoints.assignAll(items);
  }

  /// Shows this month, or the month of the last sale when this month is empty.
  Future<void> loadInitialChartData() async {
    range.value = DateRange.of(DateRangePreset.thisMonth);
    await loadChartData();

    if (orderTrendPoints.isEmpty) {
      final latest = await _repository.latestOrderDate();
      if (latest != null) {
        range.value = DateRange(
          start: DateTime(latest.year, latest.month, 1),
          end: DateTime(latest.year, latest.month + 1, 0),
        );
        await loadChartData();
      }
    }
    await loadFilteredMetrics();
  }

  /// Clearing the filter goes back to this month.
  Future<void> applyRange(DateRange value) async {
    range.value = value.isActive
        ? value
        : DateRange.of(DateRangePreset.thisMonth);
    await Future.wait([loadChartData(), loadFilteredMetrics()]);
  }
}
