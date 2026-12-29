import 'package:abpos/controllers/stock_movement_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/stock_movement_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/stock_movement.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

void main() {
  late Database db;
  final repository = StockMovementRepository();
  final everyDay = orderFilter('', DateRange.all);

  setUp(() async => db = await openShopTestDatabase());
  tearDown(() => DBProvider.instance.close());

  StockMovementScope scope(
    int productId, {
    int? variantId,
    StockMovementGroup group = StockMovementGroup.all,
  }) => (productId: productId, variantId: variantId, types: group.types);

  Future<List<StockMovement>> find(
    StockMovementScope scope, {
    OrderFilter? filter,
  }) => repository.findPage(scope, filter ?? everyDay, limit: 50);

  /// `(100, 40)` for what came in and went out.
  Future<(int, int)> totals(
    StockMovementScope scope, {
    OrderFilter? filter,
  }) async {
    final days = await repository.findTotals(scope, filter ?? everyDay);
    return days.values.fold<(int, int)>((
      0,
      0,
    ), (sum, day) => (sum.$1 + day.stockIn, sum.$2 + day.stockOut));
  }

  /// Returns one strip of the first line. Gives the id of the return.
  Future<int> giveBack(int orderId) async {
    final lines = await OrderRepository().findProductsByOrderId(orderId);
    final result = await OrderReturnRepository().createOrderReturn(
      OrderReturn(invoiceNumber: 'RET', orderId: orderId, sellerId: 1),
      [
        OrderReturnProduct(
          orderReturnId: 0,
          orderProductId: lines.first.id!,
          quantity: 1,
          isRestocked: true,
        ),
      ],
    );
    return result.id!;
  }

  test('each group has its movements and totals', () async {
    final id = await addBiogesic();
    // Another product, which must not be mixed in.
    await addBiogesic(stock: 7);
    await buyStrips(id, 10);
    final order = await sell([cartLine(id, quantity: 4)]);
    final returned = await giveBack(order);
    await OrderReturnRepository().deleteOrderReturn(returned);
    await ProductRepository().update(biogesic(id: id, stock: 80));

    final expected = {
      StockMovementGroup.all: ([-4, -10, 10, -40, 100, 24], (134, 54)),
      StockMovementGroup.sales: ([-40], (0, 40)),
      StockMovementGroup.purchases: ([100], (100, 0)),
      StockMovementGroup.returns: ([-10, 10], (10, 10)),
      StockMovementGroup.changes: ([-4, 24], (24, 4)),
    };
    for (final MapEntry(key: group, value: (quantities, sums))
        in expected.entries) {
      final rows = await find(scope(id, group: group));
      expect(rows.map((row) => row.quantity), quantities, reason: group.name);
      expect(await totals(scope(id, group: group)), sums, reason: group.name);
    }
  });

  test('every type is in exactly one group', () {
    final types = [
      for (final group in StockMovementGroup.values)
        if (group != StockMovementGroup.all) ...group.types,
    ];
    expect(types, hasLength(StockMovementType.values.length));
    expect(types.toSet(), StockMovementType.values.toSet());
  });

  test('sales, returns and purchases have their number', () async {
    final id = await addBiogesic();
    await StockRepository().setBatchStock(true);
    final purchase = await buyStrips(id, 10);
    final order = await sell([cartLine(id, quantity: 4)], subTotal: 5400);
    await giveBack(order);

    Future<String> numberIn(String table, int id) async =>
        (await db.query(
              table,
              where: 'id = ?',
              whereArgs: [id],
            )).single['invoice_number']
            as String;
    final sold = (null, order, await numberIn('orders', order));
    final bought = (purchase, null, await numberIn('purchases', purchase));

    final rows = await find(scope(id));
    expect(
      rows.map((row) => (row.purchaseId, row.orderId, row.invoiceNumber)),
      // The return, and a sale of two lines, one of them from two batches.
      [sold, sold, sold, sold, bought, (null, null, null)],
    );
    expect(rows.map((row) => (row.quantity, row.expiredDate)), [
      (10, '2099-03-31'),
      (-10, '2099-12-31'),
      (-6, '2099-12-31'),
      (-24, '2099-03-31'),
      (100, '2099-12-31'),
      // Recorded before batch stock was on.
      (24, null),
    ]);
  });

  test('dates limit the rows and the totals', () async {
    final id = await addBiogesic();
    await buyStrips(id, 10);
    await sell([cartLine(id)]);
    Future<void> setTime(String type, String time) => db.update(
      'stock_movements',
      {'created_at': time},
      where: 'type = ?',
      whereArgs: [type],
    );
    await setTime('opening', '2026-03-04T23:59:59.000');
    await setTime('purchase', '2026-03-05T00:00:00.000');
    await setTime('sale', '2026-03-06T23:59:59.999');

    final cases = {
      DateRange(start: DateTime(2026, 3, 5)): ([-10, 100], (100, 10)),
      DateRange(end: DateTime(2026, 3, 5)): ([100, 24], (124, 0)),
      DateRange(start: DateTime(2026, 3, 6), end: DateTime(2026, 3, 6)): (
        [-10],
        (0, 10),
      ),
      DateRange(start: DateTime(2026, 3, 7)): (<int>[], (0, 0)),
    };
    for (final MapEntry(key: range, value: (quantities, sums))
        in cases.entries) {
      final filter = orderFilter('', range);
      final rows = await find(scope(id), filter: filter);
      expect(rows.map((row) => row.quantity), quantities);
      expect(await totals(scope(id), filter: filter), sums);
    }
    expect((await repository.findTotals(scope(id), everyDay)).keys.toSet(), {
      '2026-03-04',
      '2026-03-05',
      '2026-03-06',
    });
  });

  test('variants have their own rows, also after one is deleted', () async {
    final id = await ProductRepository().insert(
      Product(
        sellerId: 1,
        name: 'Shirt',
        stockQuantity: 0,
        stockThreshold: 0,
        buyPrice: 0,
        sellPrice: 0,
        hasVariant: true,
        isActive: true,
      ),
    );
    Variant variant(String? name, int stock, [int? id]) => Variant(
      id: id,
      productId: 1,
      name: name,
      stockQuantity: stock,
      sellPrice: 5000,
      buyPrice: 3000,
    );
    await VariantRepository().syncForProduct(id, [
      variant('M', 5),
      variant(null, 3),
    ]);
    Future<List<(String?, int)>> rows([int? variantId]) async => [
      for (final row in await find(scope(id, variantId: variantId)))
        (row.variantName, row.quantity),
    ];
    expect(await rows(), [(null, 3), ('M', 5)]);
    expect(await rows(1), [('M', 5)]);
    expect(await totals(scope(id, variantId: 2)), (3, 0));

    await VariantRepository().syncForProduct(id, [variant('M', 5, 1)]);
    expect(await rows(), [('M', 5)]);
  });

  test('loads page after page, and another group starts again', () async {
    final id = await addBiogesic(stock: 0);
    for (var stock = 1; stock <= 60; stock++) {
      await ProductRepository().update(biogesic(id: id, stock: stock));
    }
    await buyStrips(id, 1);

    final list = StockMovementController(id);
    await list.reload();
    expect((list.items.length, list.hasMore), (50, true));
    expect(list.items.first.stockAfter, 70);
    await list.loadMore();
    expect((list.items.length, list.hasMore), (61, false));
    expect(list.items.last.stockAfter, 1);

    await list.showGroup(StockMovementGroup.changes);
    expect((list.items.length, list.hasMore), (50, true));
    expect(list.items.first.stockAfter, 60);

    await list.showGroup(StockMovementGroup.purchases);
    expect(list.items.single.quantity, 10);
    expect(list.totals.value!.values.single, (stockIn: 10, stockOut: 0));
  });
}
