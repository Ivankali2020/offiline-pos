import 'dart:async';

import 'package:abpos/controllers/paged_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// The numbers up to [count]. A search leaves only those that contain it.
class _Numbers extends PagedController<int, int> {
  _Numbers(this.count);

  int count;
  final requests = <({String query, int limit, int offset})>[];

  /// Holds back the next page until it is completed.
  Completer<void>? gate;

  @override
  Future<List<int>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) async {
    requests.add((query: filter.query, limit: limit, offset: offset));
    final gate = this.gate;
    this.gate = null;
    await gate?.future;
    return [
      for (var i = 0; i < count; i++)
        if ('$i'.contains(filter.query)) i,
    ].skip(offset).take(limit).toList();
  }

  @override
  Future<Map<String, int>> findTotals(OrderFilter filter) async => {'': count};
}

void main() {
  test('loads page after page until the end', () async {
    final list = _Numbers(120);
    await list.reload();
    expect((list.items.length, list.hasMore), (50, true));
    await list.loadMore();
    await list.loadMore();
    expect((list.items.length, list.hasMore), (120, false));
    expect(list.items, List.generate(120, (i) => i));

    await list.loadMore();
    expect(list.requests, hasLength(3));
  });

  test('a call while a page loads does not load it twice', () async {
    final list = _Numbers(120);
    await list.reload();
    await Future.wait([list.loadMore(), list.loadMore()]);
    expect(list.items, hasLength(100));
  });

  test('reloading keeps what was loaded', () async {
    final list = _Numbers(200);
    await list.reload();
    await list.loadMore();
    list.count = 201;
    await list.reload();
    expect((list.items.length, list.hasMore), (100, true));
  });

  test('another filter starts with the first page', () async {
    final list = _Numbers(200);
    await list.reload();
    await list.loadMore();
    await list.showRange(DateRange(start: DateTime(2026)));
    expect(list.requests.last, (query: '', limit: 50, offset: 0));
    expect((list.items.length, list.isFiltered), (50, true));
  });

  test('a page that comes too late is dropped', () async {
    final list = _Numbers(200);
    await list.reload();

    final gate = list.gate = Completer();
    final more = list.loadMore();
    await list.showRange(DateRange(start: DateTime(2026)));
    gate.complete();
    await more;
    expect(list.items, List.generate(50, (i) => i));
  });

  test('an old load does not replace a newer one', () async {
    final list = _Numbers(200);
    final gate = list.gate = Completer();
    final old = list.reload();
    final range = DateRange(start: DateTime(2026));
    await list.showRange(range);
    gate.complete();
    await old;
    expect(list.shownFilter.value, orderFilter('', range));
    expect(list.isLoading.value, isFalse);
  });

  testWidgets('scrolling down loads more, and a search waits for typing', (
    tester,
  ) async {
    final list = _Numbers(180);
    await list.reload();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Obx(
            () => AppListView(
              key: ValueKey(list.shownFilter.value),
              items: list.items.toList(),
              hasMore: list.hasMore,
              onLoadMore: list.loadMore,
              empty: const Text('empty'),
              itemBuilder: (item) =>
                  SizedBox(height: 80, child: Text('row $item')),
            ),
          ),
        ),
      ),
    );
    expect(list.items, hasLength(50));

    await tester.scrollUntilVisible(
      find.text('row 179'),
      600,
      maxScrolls: 100,
      scrollable: find.byType(Scrollable),
    );
    expect(list.hasMore, isFalse);

    list.requests.clear();
    list.search('1');
    await tester.pump(const Duration(milliseconds: 100));
    list.search('17');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(list.requests.map((request) => request.query), ['17']);
    // From the top.
    expect(find.text('row 17'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
