import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/local/pos_schema.dart';
import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/data/sample/sample_data_service.dart';
import 'package:abpos/data/sample/sample_shops.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:flutter/material.dart' show DateUtils, Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  Get.addTranslations(AppTranslations().keys);

  final service = SampleDataService();
  // Not a fixed day, because expired batches cannot be sold.
  final today = DateUtils.dateOnly(DateTime.now());
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  late Database db;

  Future<List<Map<String, Object?>>> query(String sql) => db.rawQuery(sql);
  Future<num> number(String sql) async =>
      (await query(sql)).single.values.single! as num;

  setUp(() async {
    Get.locale = const Locale('en', 'US');
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          for (final script in [...createTables, ...createIndexes]) {
            await db.execute(script);
          }
        },
      ),
    );
    await db.insert('sellers', {'id': 1, 'name': 'My Store'});
    await db.insert('payments', {
      'name': 'Cash',
      'is_published': 1,
      'is_cash': 1,
    });
    await db.insert('settings', {'store_name': 'My Store'});
    await db.insert('units', {'name': 'Tablet'});
    await DBProvider.instance.setTestDatabase(db);
  });

  tearDown(() => DBProvider.instance.close());

  for (final shop in SampleShop.all) {
    test('${shop.name} is complete and its numbers add up', () async {
      final now = today.add(const Duration(hours: 14, minutes: 30));
      expect(await service.isShopEmpty(), isTrue);
      await service.create(shop, now: now);
      expect(await service.isShopEmpty(), isFalse);

      const counts = {
        'products': 6,
        'orders': 12,
        'order_returns': 2,
        'purchases': 2,
        'purchase_payments': 1,
        'expanses': 6,
        'suppliers': 2,
        'payments': 3,
        'payment_accounts': 2,
        'cash_registers': 1,
        'register_movements': 2,
      };
      for (final MapEntry(key: table, value: count) in counts.entries) {
        expect(
          await number('SELECT COUNT(*) FROM $table'),
          count,
          reason: table,
        );
      }
      expect(await query('PRAGMA foreign_key_check'), isEmpty);
      expect(
        await number('SELECT COUNT(*) FROM categories'),
        inInclusiveRange(2, 5),
      );
      expect(
        await number('SELECT COUNT(DISTINCT transaction_type) FROM expanses'),
        3,
      );

      // No text is a translation key that was forgotten.
      for (final column in [
        'name FROM products',
        'name FROM categories',
        'name FROM brands',
        'name FROM attributes',
        'value FROM attribute_values',
        'name FROM suppliers',
        'name FROM expanse_categories',
        'individual_reason FROM order_return_products',
        'customer_name FROM orders WHERE customer_name IS NOT NULL',
        'description FROM expanses WHERE description IS NOT NULL',
      ]) {
        for (final row in await query('SELECT $column')) {
          expect(row.values.single, isNot(contains('_')), reason: column);
        }
      }

      // The stock is what came in minus what went out, so no sale was larger
      // than the stock.
      final stocks = <int>[];
      for (final (index, product) in shop.products.indexed) {
        final id = index + 1;
        final opening = product.variants.isEmpty
            ? product.stock
            : product.variants.fold(0, (sum, variant) => sum + variant.stock);
        final sold = await number('''
          SELECT IFNULL(SUM(quantity * conversion_rate), 0) FROM order_products
          WHERE product_id = $id''');
        final lost = await number('''
          SELECT IFNULL(SUM(rp.quantity * op.conversion_rate), 0)
          FROM order_return_products rp
          JOIN order_products op ON op.id = rp.order_product_id
          WHERE rp.is_restocked = 0 AND op.product_id = $id''');
        final bought = await number('''
          SELECT IFNULL(SUM(pp.quantity), 0) FROM purchase_products pp
          JOIN purchases p ON p.id = pp.purchase_id
          WHERE p.status = 'completed' AND pp.product_id = $id''');
        final stock = await number(
          product.variants.isEmpty
              ? 'SELECT stock_quantity FROM products WHERE id = $id'
              : 'SELECT SUM(stock_quantity) FROM variants WHERE product_id = $id',
        );
        expect(stock, opening + bought - sold - lost, reason: product.name);
        stocks.add(stock.toInt());
      }
      const limit = 3;
      expect(stocks.take(4), everyElement(greaterThan(limit)));
      expect(stocks[4], inInclusiveRange(1, limit));
      expect(stocks[5], 0);
      if (shop.products.first.variants.isNotEmpty) {
        expect(
          await number('SELECT MIN(stock_quantity) FROM variants'),
          greaterThan(0),
        );
      }

      // The movements tell the same story, in the order of time.
      expect(
        await query('''
          SELECT product_id, variant_id FROM stock_movements m
          GROUP BY product_id, variant_id
          HAVING SUM(quantity) != IFNULL(
            (SELECT stock_quantity FROM variants WHERE id = m.variant_id),
            (SELECT stock_quantity FROM products WHERE id = m.product_id))'''),
        isEmpty,
      );
      expect(
        await query('''
          SELECT a.id FROM stock_movements a
          JOIN stock_movements b ON b.id > a.id AND b.created_at < a.created_at
          WHERE a.type != 'return' AND b.type != 'return' '''),
        isEmpty,
      );

      // Only the pharmacy uses batches, and the next sale of its first product
      // can use two of them.
      final batches = await query('''
        SELECT product_id, quantity_left, sell_price, expired_date, (
          SELECT selling_price FROM product_batch_units
          WHERE batch_id = b.id ORDER BY unit_id LIMIT 1) AS strip
        FROM product_batches b WHERE quantity_left > 0
        ORDER BY product_id, expired_date''');
      if (shop == SampleShop.all.first) {
        final first = batches.where((row) => row['product_id'] == 1).toList();
        expect(first.map((row) => row['strip']), [1300, 1500]);
        expect(first.map((row) => row['quantity_left']), [27, 200]);
      } else {
        expect(batches, isEmpty);
      }
      expect(
        await number('SELECT batch_stock_enabled FROM settings'),
        shop == SampleShop.all.first ? 1 : 0,
      );

      // Yesterday 200 were missing. The register itself is off.
      final register = (await query('SELECT * FROM cash_registers')).single;
      expect(register['opened_at'], startsWith(formatDateInput(yesterday)));
      expect(register['closed_at'], startsWith(formatDateInput(yesterday)));
      expect(
        (register['counted_amount']! as num) -
            (register['expected_amount']! as num),
        -200,
      );
      expect(register['counted_amount'], greaterThan(10000));
      expect(await number('SELECT cash_register_enabled FROM settings'), 0);

      // Orders: what is left of the total, and the profit of each line.
      expect(
        await query('''
          SELECT * FROM orders o
          WHERE ABS(o.sub_total - (
            SELECT SUM(price * quantity) FROM order_products WHERE order_id = o.id
          ) - IFNULL((
            SELECT SUM(rp.quantity * op.price) FROM order_return_products rp
            JOIN order_products op ON op.id = rp.order_product_id
            WHERE op.order_id = o.id), 0)) > 0.01
             OR o.total_price < 0 OR o.change_amount < 0'''),
        isEmpty,
      );
      expect(
        await query('''
          SELECT * FROM order_products
          WHERE ABS(profit - (price - original_buy_price) * quantity) > 0.01
             OR (quantity > 0 AND profit <= 0)'''),
        isEmpty,
      );

      // A refund is lower than the price when the order had a discount.
      final refunds = await query('''
        SELECT rp.total_refund_amount AS refund, op.price, rp.is_restocked
        FROM order_return_products rp
        JOIN order_products op ON op.id = rp.order_product_id
        ORDER BY rp.id''');
      expect(refunds.map((row) => row['is_restocked']), [1, 0]);
      expect(refunds.first['refund'], lessThan(refunds.first['price']! as num));
      expect(refunds.last['refund'], refunds.last['price']);

      // Purchases: one is partly paid, one waits.
      final purchases = await query('SELECT * FROM purchases ORDER BY id');
      expect(purchases.map((row) => row['status']), ['completed', 'pending']);
      for (final row in purchases) {
        final paid = row['paid_amount']! as num;
        final due = row['due_amount']! as num;
        expect(paid + due, row['total_amount']);
        expect(due, greaterThan(0));
      }
      expect(purchases.first['paid_amount'], greaterThan(0));

      final dates = await query('''
        SELECT MIN(created_at) AS first, MAX(created_at) AS last,
          SUM(substr(created_at, 1, 10) = '${formatDateInput(today)}') AS today
        FROM orders''');
      expect(dates.single['today'], 2);
      expect(
        (dates.single['last']! as String).compareTo(now.toIso8601String()),
        lessThan(0),
      );

      // The numbers of the Overview.
      final dashboard = DashboardRepository();
      expect(
        await dashboard.totalProfit() - await dashboard.totalReturnAmount(),
        greaterThan(await dashboard.totalAllExpenses()),
      );
    });
  }

  test('works just after midnight and in Burmese', () async {
    Get.locale = const Locale('my', 'MM');
    await service.create(
      SampleShop.all.first,
      now: today.add(const Duration(minutes: 1)),
    );
    expect(
      await number(
        "SELECT COUNT(*) FROM orders WHERE created_at LIKE '${formatDateInput(today)}%'",
      ),
      2,
    );
    final names = await query('SELECT name FROM products');
    expect(names.map((row) => row['name']), contains('ပတ်တီး'));
    // The unit that was there is used again.
    expect(await number("SELECT COUNT(*) FROM units WHERE name = 'Tablet'"), 1);
  });

  test('never touches a shop that has data', () async {
    await db.insert('products', {'seller_id': 1, 'name': 'Tea'});
    await expectLater(
      service.create(SampleShop.all.first),
      throwsA(isA<ShopNotEmptyException>()),
    );
    expect(await number('SELECT COUNT(*) FROM products'), 1);
    expect(await number('SELECT COUNT(*) FROM suppliers'), 0);
    expect(await number('SELECT COUNT(*) FROM payments'), 1);
  });
}
