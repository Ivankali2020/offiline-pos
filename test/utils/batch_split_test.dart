import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/product_batch.dart';
import 'package:abpos/utils/batch_split.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shop_test_database.dart';

void main() {
  final today = DateTime(2027, 1, 15, 18);

  ProductBatch batch(
    int id,
    int left, {
    double cost = 100,
    double price = 150,
    double? stripPrice,
    double? boxPrice,
    String? expires,
    int productId = 1,
  }) => ProductBatch(
    id: id,
    productId: productId,
    expiredDate: expires,
    receivedAt: '2026-12-01',
    quantityIn: left,
    quantityLeft: left,
    buyPrice: cost,
    sellPrice: price,
    unitPrices: {'Strip': ?stripPrice, 'Box': ?boxPrice},
  );

  BatchSplit split(List<OrderProduct> lines, List<ProductBatch> batches) =>
      splitByBatch(
        lines,
        (productId, _) => batches.where((b) => b.productId == productId),
        today: today,
      );

  /// `3 x 1300 cost 1040 {1: 24, 2: 6}`
  List<String> describe(List<SoldPart> parts) => [
    for (final (:line, :takes) in parts)
      '${line.quantity} x ${line.price.round()} '
          'cost ${line.originalBuyPrice.round()} $takes',
  ];

  test('one line for each price, with the average cost', () {
    final result = split(
      [cartLine(1, quantity: 4)],
      [
        batch(1, 24, stripPrice: 1300),
        batch(2, 100, cost: 120, stripPrice: 1500),
      ],
    );
    expect(result.isComplete, isTrue);
    expect(result.total, 5400);
    expect(describe(result.parts.single), [
      '3 x 1300 cost 1040 {1: 24, 2: 6}',
      '1 x 1500 cost 1200 {2: 10}',
    ]);
    expect(result.parts.single.map((part) => part.line.profit), [780, 300]);
  });

  test('two batches with the same price stay one line', () {
    final result = split(
      [cartLine(1, quantity: 2)],
      [batch(1, 10, stripPrice: 1300), batch(2, 10, stripPrice: 1300)],
    );
    expect(describe(result.parts.single), [
      '2 x 1300 cost 1000 {1: 10, 2: 10}',
    ]);
  });

  test('expired batches are not sold, but on the last day they are', () {
    final batches = [
      batch(1, 5, expires: '2027-01-14', price: 100),
      batch(2, 5, expires: '2027-01-15', price: 110),
      batch(3, 5, price: 120),
    ];
    final line = cartLine(1, quantity: 7, unit: null, size: 1, price: 120);
    final result = split([line], batches);
    expect(result.isComplete, isTrue);
    expect(describe(result.parts.single), [
      '5 x 110 cost 100 {2: 5}',
      '2 x 120 cost 100 {3: 2}',
    ]);
    expect(split([line.withQuantity(11)], batches).isComplete, isFalse);
  });

  test('lines of one product in two units share the batches', () {
    final result = split(
      [
        cartLine(1, quantity: 1),
        cartLine(1, quantity: 6, unit: 'Tablet', size: 1, price: 170),
      ],
      [
        batch(1, 14, stripPrice: 1300),
        batch(2, 100, price: 170, stripPrice: 1500),
      ],
    );
    expect(describe(result.parts.first), ['1 x 1300 cost 1000 {1: 10}']);
    expect(describe(result.parts.last), [
      '4 x 150 cost 100 {1: 4}',
      '2 x 170 cost 100 {2: 2}',
    ]);
  });

  test('a box can come from three batches', () {
    final result = split(
      [cartLine(1, unit: 'Box', size: 100, price: 14000)],
      [
        batch(1, 30, boxPrice: 12000),
        batch(2, 30, cost: 110),
        batch(3, 60, cost: 120, boxPrice: 13000),
      ],
    );
    expect(describe(result.parts.single), [
      '1 x 12000 cost 11100 {1: 30, 2: 30, 3: 40}',
    ]);
  });

  test('a unit without a price in the batch keeps its own', () {
    final result = split([cartLine(1, price: 1400)], [batch(1, 10)]);
    expect(result.total, 1400);
  });
}
