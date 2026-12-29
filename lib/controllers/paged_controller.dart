import 'dart:async';
import 'dart:math';

import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:get/get.dart';

/// A long list, newest first, that loads more rows [T] while the user scrolls.
/// The search and the totals [D] of each day cover all rows, also those that are
/// not loaded, so SQLite does both.
abstract class PagedController<T, D> extends GetxController {
  static const pageSize = 50;

  /// The rows loaded so far.
  final RxList<T> items = <T>[].obs;
  final RxBool isLoading = true.obs;

  /// Whether there are rows after [items].
  bool hasMore = false;

  /// The totals of each day by its [dayOf] text. Null until they are known,
  /// which can take longer than the first rows.
  final Rxn<Map<String, D>> totals = Rxn<Map<String, D>>();

  /// The filter that [items] belong to.
  final Rxn<OrderFilter> shownFilter = Rxn<OrderFilter>();

  String _query = '';
  final Rx<DateRange> _dateRange = DateRange.all.obs;
  Timer? _searchTimer;

  /// Counts the loads, so that an old one cannot replace the rows of a new one.
  int _loads = 0;
  bool _isReloading = false;
  bool _isLoadingMore = false;

  DateRange get dateRange => _dateRange.value;

  /// Whether a search or dates may be the reason that there are no rows.
  bool get isFiltered => shownFilter.value != orderFilter('', DateRange.all);

  Future<List<T>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  });

  Future<Map<String, D>> findTotals(OrderFilter filter);

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    super.onClose();
  }

  Future<void> showRange(DateRange range) {
    _dateRange.value = range;
    return reload();
  }

  /// Waits until the user stops typing.
  void search(String text) {
    _query = text;
    _searchTimer?.cancel();
    // The page clears its search when it closes, maybe after this did.
    if (isClosed) return;
    _searchTimer = Timer(const Duration(milliseconds: 250), reload);
  }

  /// Reads the rows again. Keeps as many as were loaded, so that the user stays
  /// at the same place, unless the filter changed.
  Future<void> reload() async {
    final load = ++_loads;
    _isReloading = true;
    _dateRange.value = dateRange.upToDate;
    final filter = orderFilter(_query, dateRange);
    final isSameFilter = filter == shownFilter.value;
    final limit = isSameFilter ? max(pageSize, items.length) : pageSize;

    try {
      final rows = await findPage(filter, limit: limit);
      if (load != _loads) return;
      if (!isSameFilter) totals.value = null;
      hasMore = rows.length == limit;
      shownFilter.value = filter;
      items.assignAll(rows);
    } finally {
      if (load == _loads) {
        _isReloading = false;
        isLoading.value = false;
      }
    }

    final newTotals = await findTotals(filter);
    if (load == _loads) totals.value = newTotals;
  }

  /// Adds the next rows. The list calls this again whenever its end is near, so
  /// a call that comes too early is ignored.
  Future<void> loadMore() async {
    final filter = shownFilter.value;
    if (!hasMore || _isReloading || _isLoadingMore || filter == null) return;
    final load = _loads;
    _isLoadingMore = true;
    try {
      final rows = await findPage(
        filter,
        limit: pageSize,
        offset: items.length,
      );
      // The rows were read again in the meantime.
      if (load != _loads) return;
      hasMore = rows.length == pageSize;
      items.addAll(rows);
    } finally {
      _isLoadingMore = false;
    }
  }
}
