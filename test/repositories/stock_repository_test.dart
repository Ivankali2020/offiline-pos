import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_batch.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/variant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

void main() {
  late Database db;
  final stock = StockRepository();

  setUp(() async => db = await openShopTestDatabase());
  tearDown(() => DBProvider.instance.close());

  /// `type quantity stock_after`, oldest first.
  Future<List<String>> movements() async => [
    for (final row in await db.query('stock_movements', orderBy: 'id'))
      '${row['type']} ${row['quantity']} ${row['stock_after']}',
  ];

  Future<List<ProductBatch>> batches() => StockRepository.findBatchesIn(db);

  /// `10 2099-03-31`, in the order they are sold.
  Future<List<String>> left() async => [
    for (final batch in await batches())
      '${batch.quantityLeft} ${batch.expiredDate}',
  ];

  Future<int> stockOf(String table, int id) async =>
      (await db.query(
            table,
            where: 'id = ?',
            whereArgs: [id],
          )).single['stock_quantity']
          as int;

  /// The last movement of everything has its stock, and the movements and the
  /// batches add up to it.
  Future<void> expectConsistent({bool withBatches = true}) async {
    final rows = await db.rawQuery('''
      SELECT id AS product_id, NULL AS variant_id, stock_quantity AS stock,
        expired_date
      FROM products WHERE has_variant = 0
      UNION ALL
      SELECT product_id, id, stock_quantity, expired_date FROM variants''');
    for (final row in rows) {
      final key = [row['product_id'], row['variant_id'] ?? 0];
      final moved = await db.rawQuery(
        '''
        SELECT IFNULL(SUM(quantity), 0) AS total, (
          SELECT stock_after FROM stock_movements
          WHERE product_id = ?1 AND IFNULL(variant_id, 0) = ?2 ORDER BY id DESC LIMIT 1
        ) AS last
        FROM stock_movements WHERE product_id = ?1 AND IFNULL(variant_id, 0) = ?2''',
        key,
      );
      expect(moved.single['total'], row['stock']);
      expect(moved.single['last'] ?? 0, row['stock']);

      if (!withBatches) continue;
      final inBatches = await db.rawQuery(
        '''
        SELECT IFNULL(SUM(quantity_left), 0) AS total,
          MIN(CASE WHEN quantity_left > 0 THEN expired_date END) AS first
        FROM product_batches WHERE product_id = ? AND IFNULL(variant_id, 0) = ?''',
        key,
      );
      expect(inBatches.single['total'], row['stock']);
      expect(inBatches.single['first'], row['expired_date']);
    }
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    expect(
      await db.query('product_batches', where: 'quantity_left < 0'),
      isEmpty,
    );
  }

  Future<int> giveBack(int orderId, int quantity, {int line = 0}) async {
    final lines = await OrderRepository().findProductsByOrderId(orderId);
    final result = await OrderReturnRepository().createOrderReturn(
      OrderReturn(invoiceNumber: 'RET', orderId: orderId, sellerId: 1),
      [
        OrderReturnProduct(
          orderReturnId: 0,
          orderProductId: lines[line].id!,
          quantity: quantity,
          isRestocked: true,
        ),
      ],
    );
    return result.id!;
  }

  group('without batches', () {
    test('every change writes a movement', () async {
      final id = await addBiogesic();
      await buyStrips(id, 10);
      final order = await sell([cartLine(id, quantity: 4)]);
      final returned = await giveBack(order, 1);
      await OrderReturnRepository().deleteOrderReturn(returned);
      await ProductRepository().update(biogesic(id: id, stock: 80));
      // Saved without a change of the stock.
      await ProductRepository().update(biogesic(id: id, stock: 80));

      expect(await movements(), [
        'opening 24 24',
        'purchase 100 124',
        'sale -40 84',
        'return 10 94',
        'return_deleted -10 84',
        'adjust -4 80',
      ]);
      expect(await stockOf('products', id), 80);
      expect(await db.query('product_batches'), isEmpty);
      await expectConsistent(withBatches: false);
    });

    test('a sale stops at a stock of 0', () async {
      final id = await addBiogesic(stock: 5);
      await sell([cartLine(id)]);
      expect(await movements(), ['opening 5 5', 'sale -5 0']);
    });

    test('variants have their own movements', () async {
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
      Variant variant(String name, int stock, {int? id}) => Variant(
        id: id,
        productId: 1,
        name: name,
        stockQuantity: stock,
        sellPrice: 5000,
        buyPrice: 3000,
      );
      final repository = VariantRepository();
      await repository.syncForProduct(id, [variant('M', 5), variant('L', 0)]);
      await repository.syncForProduct(id, [variant('M', 7, id: 1)]);
      expect(await movements(), ['opening 5 5', 'adjust 2 7']);

      await stock.setBatchStock(true);
      expect(await left(), ['7 null']);
      await sell([
        cartLine(
          id,
          variantId: 1,
          quantity: 2,
          unit: null,
          size: 1,
          price: 5000,
        ),
      ]);
      expect(await stockOf('variants', 1), 5);
      await expectConsistent();

      // Its movements and batches go with a product that has no sales.
      final other = await addBiogesic();
      await ProductRepository().delete(other);
      await expectConsistent();
    });
  });

  group('with batches', () {
    test('sells, returns and undoes a return at two prices', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      expect(await left(), ['24 2099-03-31']);
      await buyStrips(id, 10);
      expect(await left(), ['24 2099-03-31', '100 2099-12-31']);

      final order = await sell([cartLine(id, quantity: 4)], subTotal: 5400);
      final lines = await OrderRepository().findProductsByOrderId(order);
      expect(
        lines.map((line) => (line.quantity, line.price, line.profit.round())),
        [(3, 1300, 780), (1, 1500, 300)],
      );
      expect(await left(), ['84 2099-12-31']);
      await expectConsistent();

      // The earliest expiry date gets its pieces first.
      final returned = await giveBack(order, 1);
      expect(await left(), ['10 2099-03-31', '84 2099-12-31']);
      await expectConsistent();

      await OrderReturnRepository().deleteOrderReturn(returned);
      expect(await left(), ['84 2099-12-31']);
      await expectConsistent();

      await giveBack(order, 3);
      await giveBack(order, 1, line: 1);
      expect(await left(), ['24 2099-03-31', '100 2099-12-31']);
      await expectConsistent();
    });

    test('undoing a return whose pieces were sold again', () async {
      final id = await addBiogesic(stock: 10);
      await stock.setBatchStock(true);
      final order = await sell([cartLine(id)]);
      final returned = await giveBack(order, 1);
      await sell([cartLine(id)]);
      await OrderReturnRepository().deleteOrderReturn(returned);
      expect(await stockOf('products', id), -10);
      expect(await left(), isEmpty);

      // The next purchase first fills what is missing.
      await buyStrips(id, 3);
      expect(await stockOf('products', id), 20);
      expect(await left(), ['20 2099-12-31']);
    });

    test('refuses a sale that does not match the batches', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      await buyStrips(id, 1);
      for (final sale in [
        // Another price than the customer saw, and more than there is.
        () => sell([cartLine(id, quantity: 4)], subTotal: 5200),
        () => sell([cartLine(id, quantity: 5)], subTotal: 5400),
      ]) {
        await expectLater(sale(), throwsA(isA<StockChangedException>()));
      }
      expect(await db.query('orders'), isEmpty);
      await expectConsistent();
    });

    test('never sells an expired batch, and removes it', () async {
      final id = await addBiogesic(expiredDate: '2020-01-01');
      await stock.setBatchStock(true);
      await expectLater(
        sell([cartLine(id)]),
        throwsA(isA<StockChangedException>()),
      );
      await buyStrips(id, 2, price: 1300);
      await sell([cartLine(id)]);
      expect(await left(), ['24 2020-01-01', '10 2099-12-31']);

      await stock.removeExpired((await batches()).first);
      expect(await left(), ['10 2099-12-31']);
      expect((await movements()).last, 'expired -24 10');
      await expectConsistent();
    });

    test('the first time, every product with stock gets one batch', () async {
      final withUnit = await addBiogesic(expiredDate: '2099-03-31 00:00:00');
      await addBiogesic(stock: 0);
      final withVariants = await addBiogesic(stock: 0, expiredDate: null);
      await db.update(
        'products',
        {'has_variant': 1},
        where: 'id = ?',
        whereArgs: [withVariants],
      );
      for (final (name, count) in [('M', 5), ('L', -2)]) {
        await db.insert('variants', {
          'product_id': withVariants,
          'name': name,
          'stock_quantity': count,
          'sell_price': 5000,
          'buy_price': 3000,
        });
      }

      await stock.setBatchStock(true);
      final rows = await batches();
      expect(rows.map((batch) => (batch.productId, batch.variantId)), [
        (withUnit, null),
        (withVariants, 1),
      ]);
      expect(await left(), ['24 2099-03-31', '5 null']);
      expect(rows.first.unitPrices, {'Strip': 1300});
      expect((rows.last.buyPrice, rows.last.sellPrice), (3000, 5000));
      expect((await db.query('products')).map((row) => row['expired_date']), [
        '2099-03-31',
        null,
        null,
      ]);
    });

    test('turning it off and on again makes the batches add up', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      await buyStrips(id, 10);
      await stock.setBatchStock(false);

      // Sold without batches, so the batches do not know about it.
      await sell([cartLine(id, quantity: 3)]);
      expect(await left(), ['24 2099-03-31', '100 2099-12-31']);
      await stock.setBatchStock(true);
      expect(await left(), ['94 2099-12-31']);
      await expectConsistent();

      await stock.setBatchStock(false);
      final order = await sell([cartLine(id)]);
      await buyStrips(id, 2, price: 1700, expiredDate: null);
      await stock.setBatchStock(true);
      expect((await batches()).map((batch) => batch.quantityLeft), [94, 10]);

      // Sold while it was off, returned while it is on.
      await giveBack(order, 1);
      await expectConsistent();
    });

    test(
      'a changed price is for all batches, an unchanged one is not',
      () async {
        final id = await addBiogesic();
        await stock.setBatchStock(true);
        await buyStrips(id, 10);
        Future<void> save({
          required double sellPrice,
          required double strip,
        }) async {
          await ProductRepository().update(
            biogesic(id: id, stock: 124, buyPrice: 120, sellPrice: sellPrice),
          );
          await ProductUnitRepository().replaceForProduct(id, [
            ProductUnit(
              productId: id,
              unitId: 2,
              conversionRate: 10,
              sellingPrice: strip,
            ),
          ]);
        }

        Future<List<(double, double?)>> prices() async => [
          for (final batch in await batches())
            (batch.sellPrice, batch.unitPrices['Strip']),
        ];
        expect(await prices(), [(150, 1300), (150, 1500)]);
        await save(sellPrice: 150, strip: 1500);
        expect(await prices(), [(150, 1300), (150, 1500)]);
        expect((await batches()).map((batch) => batch.buyPrice), [100, 120]);
        await save(sellPrice: 160, strip: 1600);
        expect(await prices(), [(160, 1600), (160, 1600)]);
        await expectConsistent();
      },
    );

    test('batches can be added and corrected', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      await stock.addBatch(
        (productId: id, variantId: null),
        quantity: 6,
        expiredDate: '2099-01-31',
        batchNumber: 'A1',
      );
      expect(await left(), ['6 2099-01-31', '24 2099-03-31']);
      await stock.updateBatch(
        (await batches()).last,
        quantityLeft: 20,
        expiredDate: '2098-01-31',
      );
      expect(await left(), ['20 2098-01-31', '6 2099-01-31']);
      expect((await batches()).last.batchNumber, 'A1');
      expect((await batches()).first.unitPrices, {'Strip': 1300});
      expect(await movements(), [
        'opening 24 24',
        'adjust 6 30',
        'adjust -4 26',
      ]);
      await expectConsistent();
    });

    test('a product without its base unit keeps its batches', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      await buyStrips(id, 10);
      final product = biogesic(id: id, stock: 124, buyPrice: 120);
      await ProductRepository().update(
        Product.fromMap({...product.toMap(), 'base_unit_id': null}),
      );
      expect(await left(), ['24 2099-03-31', '100 2099-12-31']);
      await expectConsistent();
    });

    test('another base unit starts with one new batch', () async {
      final id = await addBiogesic();
      await stock.setBatchStock(true);
      await buyStrips(id, 10);
      await ProductRepository().update(
        biogesic(id: id, stock: 12, sellPrice: 1300, baseUnitId: strip),
      );
      final batch = (await batches()).single;
      expect((batch.quantityLeft, batch.sellPrice), (12, 1300));
      await expectConsistent();
    });
  });
}
