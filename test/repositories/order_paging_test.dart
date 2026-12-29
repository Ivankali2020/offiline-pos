import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_product_repository.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../order_test_database.dart';

void main() {
  final orders = OrderRepository();
  final sold = OrderProductRepository();
  final all = orderFilter('', DateRange.all);
  late Database db;

  setUp(() async {
    db = await openOrderTestDatabase();
    // The app writes a T, the seed rows have a space.
    await insertOrder(db, 1, '2026-03-05 23:59:59', customer: '100% Cotton');
    await insertOrder(db, 2, '2026-03-06T08:00:00.000', discount: 20);
    await insertOrder(db, 3, '2026-03-06 09:00:00', isShirt: true, quantity: 2);
    await insertOrder(db, 4, '2026-03-06 09:00:00', customer: 'Aung');
    await insertOrder(db, 5, '2026-03-07T00:00:00.000', quantity: 0);
  });
  tearDown(() => db.close());

  Future<List<int?>> ids(OrderFilter filter, {bool returnable = false}) async =>
      [
        for (final entry in await orders.findPage(
          filter,
          limit: 50,
          onlyReturnable: returnable,
        ))
          entry.order.id,
      ];

  test('pages follow each other, newest first', () async {
    final found = <int?>[];
    for (var offset = 0; offset < 6; offset += 2) {
      final page = await orders.findPage(all, limit: 2, offset: offset);
      found.addAll(page.map((entry) => entry.order.id));
    }
    expect(found, [5, 4, 3, 2, 1]);

    final lines = [
      ...await sold.findPage(all, limit: 3),
      ...await sold.findPage(all, limit: 3, offset: 3),
    ];
    expect(lines.map((line) => line.orderId), [5, 4, 3, 2, 1]);
  });

  test('an order comes with its products', () async {
    final page = await orders.findPage(all, limit: 50);
    final shirt = page.singleWhere((entry) => entry.order.id == 3).summary;
    expect(shirt.items, 'Shirt (Red) ×2');
    expect(shirt.quantity, 2);
    expect(shirt.profit, 80);
    // 40 without the discount.
    expect(
      page.singleWhere((e) => e.order.id == 2).summary.profit,
      closeTo(20, 0.001),
    );
  });

  test('finds orders by day', () async {
    final day = DateTime(2026, 3, 6);
    expect(await ids(orderFilter('', DateRange(start: day, end: day))), [
      4,
      3,
      2,
    ]);
    expect(await ids(orderFilter('', DateRange(end: day))), [4, 3, 2, 1]);
    expect(await ids(orderFilter('', DateRange(start: day))), [5, 4, 3, 2]);
  });

  test('finds orders by text', () async {
    Future<List<int?>> search(String text) =>
        ids(orderFilter(text, DateRange.all));
    expect(await search(' aung '), [4]);
    expect(await search('inv-2'), [2]);
    expect(await search('shirt (red)'), [3]);
    // Not a wildcard.
    expect(await search('%'), [1]);
    expect(await search('_'), isEmpty);
    expect(await search("'"), isEmpty);
  });

  test('leaves out orders with nothing to return', () async {
    expect(await ids(all, returnable: true), [4, 3, 2, 1]);
    final totals = await orders.findTotals(all, onlyReturnable: true);
    expect(totals.keys, isNot(contains('2026-03-07')));
  });

  test('totals count all rows of a day, not only one page', () async {
    final byDay = await orders.findTotals(all);
    expect(byDay['2026-03-06'], (count: 3, amount: 380.0));
    expect(byDay['2026-03-05'], (count: 1, amount: 100.0));

    final soldByDay = await sold.findTotals(all);
    expect(soldByDay['2026-03-06'], (
      quantity: 4,
      amount: 380.0,
      profit: 140.0,
    ));
    expect(await sold.findTotals(orderFilter('shirt', DateRange.all)), {
      '2026-03-06': (quantity: 2, amount: 200.0, profit: 80.0),
    });
  });

  test('SQLite uses the index instead of sorting all orders', () async {
    final plan = await db.rawQuery(
      'EXPLAIN QUERY PLAN SELECT * FROM orders o '
      'ORDER BY $orderTime DESC, o.id DESC LIMIT 50',
    );
    expect('$plan', contains('idx_orders_time'));
    expect('$plan', isNot(contains('TEMP B-TREE')));
  });
}
