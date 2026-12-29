import 'dart:math';

import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/product_batch.dart';
import 'package:abpos/models/stock_movement.dart';
import 'package:sqflite/sqflite.dart';

/// What has a stock of its own: a product, or one of its variants.
typedef StockKey = ({int productId, int? variantId});

/// Thrown when a cart no longer matches the batches, for example because one
/// expired at midnight.
class StockChangedException implements Exception {
  const StockChangedException();
}

/// The stock of products and variants. Every change of it goes through here, so
/// that it writes a row in `stock_movements` in the same transaction and, with
/// batch stock, also changes the batches.
///
/// `stock_quantity` stays the total. The batches add up to it, see [_settle].
class StockRepository {
  /// The batch that expires first is sold first. Those without a date come after
  /// them, the oldest one first.
  static const _sellingOrder =
      'b.expired_date IS NULL, b.expired_date, b.received_at, b.id';

  static const _isKey = 'product_id = ? AND IFNULL(variant_id, 0) = ?';

  static List<Object> _keyArguments(StockKey key) => [
    key.productId,
    key.variantId ?? 0,
  ];

  static String _tableOf(StockKey key) =>
      key.variantId == null ? 'products' : 'variants';

  static int _idOf(StockKey key) => key.variantId ?? key.productId;

  static String _now() => DateTime.now().toIso8601String();

  static Future<bool> usesBatches(DatabaseExecutor db) async {
    final rows = await db.query(
      'settings',
      columns: ['batch_stock_enabled'],
      limit: 1,
    );
    return rows.firstOrNull?['batch_stock_enabled'] == 1;
  }

  /// The highest number of `BTH-00001`, `BTH-00002` and so on, also in purchases
  /// that wait for the stock. 0 when there is none.
  Future<int> findLastBatchNumber() async {
    final db = await DBProvider.instance.database;
    final rows = await db.rawQuery('''
      SELECT MAX(CAST(SUBSTR(batch_number, 5) AS INTEGER)) FROM (
        SELECT batch_number FROM product_batches
        UNION ALL
        SELECT batch_number FROM purchase_products
      )
      WHERE batch_number GLOB 'BTH-[0-9]*'
        AND SUBSTR(batch_number, 5) NOT GLOB '*[^0-9]*'
      ''');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// The batches with stock, also the expired ones, in the order they are sold.
  /// Without [productId] those of all products.
  static Future<List<ProductBatch>> findBatchesIn(
    DatabaseExecutor db, {
    int? productId,
  }) async {
    final where = productId == null ? '' : 'AND b.product_id = ?';
    final arguments = [?productId];
    final prices = <int, Map<String, double>>{};
    for (final row in await db.rawQuery('''
      SELECT bu.batch_id, u.name, bu.selling_price
      FROM product_batch_units bu
      JOIN product_batches b ON b.id = bu.batch_id
      JOIN units u ON u.id = bu.unit_id
      WHERE b.quantity_left > 0 $where
      ''', arguments)) {
      final name = (row['name'] as String).trim();
      prices.putIfAbsent(row['batch_id'] as int, () => {})[name] =
          (row['selling_price'] as num).toDouble();
    }

    final rows = await db.rawQuery('''
      SELECT b.* FROM product_batches b
      WHERE b.quantity_left > 0 $where
      ORDER BY $_sellingOrder
      ''', arguments);
    return [
      for (final row in rows)
        ProductBatch.fromMap(row, unitPrices: prices[row['id']] ?? const {}),
    ];
  }

  /// The batches with stock of all products, or null while batch stock is off.
  Future<List<ProductBatch>?> findBatches() async {
    final db = await DBProvider.instance.database;
    return await usesBatches(db) ? findBatchesIn(db) : null;
  }

  // ---------------------------------------------------------------------------
  // Changes in the transaction of another repository
  // ---------------------------------------------------------------------------

  /// Takes a sold line out of the stock. [takes] are the pieces of each batch,
  /// and empty while batch stock is off.
  static Future<void> sell(
    Transaction txn,
    StockKey key, {
    required int quantity,
    required Map<int, int> takes,
    required int orderProductId,
  }) async {
    if (takes.isEmpty) {
      await _change(
        txn,
        key,
        -quantity,
        StockMovementType.sale,
        orderProductId: orderProductId,
      );
    }
    for (final MapEntry(key: batchId, value: taken) in takes.entries) {
      await _change(
        txn,
        key,
        -taken,
        StockMovementType.sale,
        batchId: batchId,
        orderProductId: orderProductId,
      );
    }
    await _settle(txn, key);
  }

  /// Puts returned pieces back into the batches they were sold from. Nobody
  /// knows which of them the customer brings, so the batch that expires first
  /// gets them first.
  static Future<void> restock(
    Transaction txn,
    StockKey key, {
    required int quantity,
    required int orderProductId,
    required int orderReturnId,
  }) async {
    var rest = quantity;
    if (await usesBatches(txn)) {
      final sold = await txn.rawQuery(
        '''
        SELECT m.batch_id, -SUM(m.quantity) AS sold
        FROM stock_movements m
        JOIN product_batches b ON b.id = m.batch_id
        WHERE m.order_product_id = ?
        GROUP BY m.batch_id
        HAVING SUM(m.quantity) < 0
        ORDER BY $_sellingOrder
        ''',
        [orderProductId],
      );
      for (final row in sold) {
        final back = min(rest, row['sold'] as int);
        await _change(
          txn,
          key,
          back,
          StockMovementType.orderReturn,
          batchId: row['batch_id'] as int,
          orderProductId: orderProductId,
          orderReturnId: orderReturnId,
        );
        rest -= back;
      }
    }
    // Everything, or what was sold while batch stock was off.
    await _change(
      txn,
      key,
      rest,
      StockMovementType.orderReturn,
      orderProductId: orderProductId,
      orderReturnId: orderReturnId,
    );
    await _settle(txn, key);
  }

  /// Takes the pieces of a return out of the stock again, from the batches that
  /// got them as long as they are still there.
  static Future<void> undoRestock(
    Transaction txn,
    StockKey key, {
    required int quantity,
    required int orderProductId,
    required int orderReturnId,
  }) async {
    var rest = quantity;
    if (await usesBatches(txn)) {
      final returned = await txn.rawQuery(
        '''
        SELECT m.batch_id, SUM(m.quantity) AS returned, b.quantity_left
        FROM stock_movements m
        JOIN product_batches b ON b.id = m.batch_id
        WHERE m.order_product_id = ? AND m.order_return_id = ?
        GROUP BY m.batch_id
        ORDER BY $_sellingOrder
        ''',
        [orderProductId, orderReturnId],
      );
      for (final row in returned) {
        final taken = min(
          rest,
          min(row['returned'] as int, row['quantity_left'] as int),
        );
        await _change(
          txn,
          key,
          -taken,
          StockMovementType.returnDeleted,
          batchId: row['batch_id'] as int,
          orderProductId: orderProductId,
          orderReturnId: orderReturnId,
        );
        rest -= taken;
      }
    }
    await _change(
      txn,
      key,
      -rest,
      StockMovementType.returnDeleted,
      orderProductId: orderProductId,
      orderReturnId: orderReturnId,
    );
    await _settle(txn, key);
  }

  /// Adds a purchased line. The product must already have the prices of the
  /// purchase, because the new batch copies them.
  static Future<void> receive(
    Transaction txn,
    StockKey key, {
    required int quantity,
    required int purchaseProductId,
    String? expiredDate,
    String? batchNumber,
  }) async {
    final batchId = await usesBatches(txn)
        ? await _insertBatch(
            txn,
            key,
            quantity,
            expiredDate: expiredDate,
            batchNumber: batchNumber,
            purchaseProductId: purchaseProductId,
          )
        : null;
    await _change(
      txn,
      key,
      quantity,
      StockMovementType.purchase,
      batchId: batchId,
      purchaseProductId: purchaseProductId,
    );
    await _settle(txn, key);
  }

  /// Records that a product or variant was saved with another stock than
  /// [before]. The row already has the new number.
  static Future<void> recordSaved(
    Transaction txn,
    StockKey key, {
    required int before,
    required StockMovementType type,
  }) async {
    final stock = await _findStock(txn, key);
    if (stock != before) {
      await _insertMovement(txn, key, stock - before, stock, type);
    }
    await _settle(txn, key);
  }

  /// Gives every batch with stock the prices that were changed on the product.
  /// Null keeps the prices of the batches.
  static Future<void> updateBatchPrices(
    Transaction txn,
    StockKey key, {
    double? buyPrice,
    double? sellPrice,
  }) async {
    if (buyPrice == null && sellPrice == null) return;
    await txn.update(
      'product_batches',
      {'buy_price': ?buyPrice, 'sell_price': ?sellPrice, 'updated_at': _now()},
      where: '$_isKey AND quantity_left > 0',
      whereArgs: _keyArguments(key),
    );
  }

  /// Empties the batches of a product whose stock counts another unit now. The
  /// new stock becomes a new batch when the product is recorded.
  static Future<void> closeBatches(Transaction txn, StockKey key) async {
    await txn.update(
      'product_batches',
      {'quantity_left': 0, 'updated_at': _now()},
      where: _isKey,
      whereArgs: _keyArguments(key),
    );
  }

  // ---------------------------------------------------------------------------
  // Changes from the pages
  // ---------------------------------------------------------------------------

  /// Turning it on compares the batches with the stock of every product, so that
  /// they add up again.
  Future<void> setBatchStock(bool isOn) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await txn.update('settings', {
        'batch_stock_enabled': isOn ? 1 : 0,
        'updated_at': _now(),
      });
      if (isOn) await _settleAll(txn);
    });
  }

  Future<void> addBatch(
    StockKey key, {
    required int quantity,
    String? expiredDate,
    String? batchNumber,
  }) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      final batchId = await _insertBatch(
        txn,
        key,
        quantity,
        expiredDate: expiredDate,
        batchNumber: batchNumber,
      );
      await _change(
        txn,
        key,
        quantity,
        StockMovementType.adjust,
        batchId: batchId,
      );
      await _settle(txn, key);
    });
  }

  /// Saves what was typed in for [batch]. [quantityLeft] is the new count.
  Future<void> updateBatch(
    ProductBatch batch, {
    required int quantityLeft,
    String? expiredDate,
    String? batchNumber,
  }) async {
    final key = (productId: batch.productId, variantId: batch.variantId);
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await txn.update(
        'product_batches',
        {
          'expired_date': expiredDate,
          'batch_number': batchNumber,
          'updated_at': _now(),
        },
        where: 'id = ?',
        whereArgs: [batch.id],
      );
      final left = await _findLeft(txn, batch.id);
      await _change(
        txn,
        key,
        quantityLeft - left,
        StockMovementType.adjust,
        batchId: batch.id,
      );
      await _settle(txn, key);
    });
  }

  /// Takes everything that is left of an expired [batch] out of the stock.
  Future<void> removeExpired(ProductBatch batch) async {
    final key = (productId: batch.productId, variantId: batch.variantId);
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await _change(
        txn,
        key,
        -await _findLeft(txn, batch.id),
        StockMovementType.expired,
        batchId: batch.id,
      );
      await _settle(txn, key);
    });
  }

  // ---------------------------------------------------------------------------

  static Future<int> _findStock(DatabaseExecutor db, StockKey key) async {
    final rows = await db.query(
      _tableOf(key),
      columns: ['stock_quantity'],
      where: 'id = ?',
      whereArgs: [_idOf(key)],
    );
    return rows.single['stock_quantity'] as int;
  }

  static Future<int> _findLeft(DatabaseExecutor db, int batchId) async {
    final rows = await db.query(
      'product_batches',
      columns: ['quantity_left'],
      where: 'id = ?',
      whereArgs: [batchId],
    );
    return rows.single['quantity_left'] as int;
  }

  /// Adds [quantity] base units, or takes them away when it is below 0. A sale
  /// stops at a stock of 0.
  static Future<void> _change(
    Transaction txn,
    StockKey key,
    int quantity,
    StockMovementType type, {
    int? batchId,
    int? orderProductId,
    int? orderReturnId,
    int? purchaseProductId,
  }) async {
    final before = await _findStock(txn, key);
    final after = type == StockMovementType.sale
        ? max(min(before, 0), before + quantity)
        : before + quantity;
    if (after == before) return;

    await txn.update(
      _tableOf(key),
      {'stock_quantity': after},
      where: 'id = ?',
      whereArgs: [_idOf(key)],
    );
    if (batchId != null) {
      await txn.rawUpdate(
        '''
        UPDATE product_batches
        SET quantity_left = quantity_left + ?, updated_at = ?
        WHERE id = ?
        ''',
        [after - before, _now(), batchId],
      );
    }
    await _insertMovement(
      txn,
      key,
      after - before,
      after,
      type,
      batchId: batchId,
      orderProductId: orderProductId,
      orderReturnId: orderReturnId,
      purchaseProductId: purchaseProductId,
    );
  }

  static Future<void> _insertMovement(
    Transaction txn,
    StockKey key,
    int quantity,
    int stockAfter,
    StockMovementType type, {
    int? batchId,
    int? orderProductId,
    int? orderReturnId,
    int? purchaseProductId,
  }) async {
    await txn.insert('stock_movements', {
      'product_id': key.productId,
      'variant_id': key.variantId,
      'batch_id': batchId,
      'type': type.value,
      'quantity': quantity,
      'stock_after': stockAfter,
      'order_product_id': orderProductId,
      'order_return_id': orderReturnId,
      'purchase_product_id': purchaseProductId,
      'created_at': _now(),
    });
  }

  /// Creates a batch with the prices the product has now. It is empty until
  /// [_change] or [_settle] adds its pieces.
  static Future<int> _insertBatch(
    Transaction txn,
    StockKey key,
    int quantity, {
    String? expiredDate,
    String? batchNumber,
    int? purchaseProductId,
  }) async {
    final prices = await txn.query(
      _tableOf(key),
      columns: ['buy_price', 'sell_price'],
      where: 'id = ?',
      whereArgs: [_idOf(key)],
    );
    final now = _now();
    final id = await txn.insert('product_batches', {
      ...prices.single,
      'product_id': key.productId,
      'variant_id': key.variantId,
      'purchase_product_id': purchaseProductId,
      'batch_number': batchNumber,
      'expired_date': expiredDate,
      'received_at': now,
      'quantity_in': quantity,
      'quantity_left': 0,
      'created_at': now,
      'updated_at': now,
    });
    if (key.variantId == null) {
      await txn.execute(
        '''
        INSERT INTO product_batch_units (batch_id, unit_id, selling_price)
        SELECT ?, unit_id, selling_price FROM product_units WHERE product_id = ?
        ''',
        [id, key.productId],
      );
    }
    return id;
  }

  /// Does [_settle] for all products and variants. One call for each of them
  /// would take many seconds in a big shop.
  static Future<void> _settleAll(Transaction txn) async {
    const sources = [
      (
        table: 'products',
        productId: 'products.id',
        variantId: 'NULL',
        stock:
            'CASE WHEN products.has_variant = 1 THEN 0 '
            'ELSE MAX(products.stock_quantity, 0) END',
      ),
      (
        table: 'variants',
        productId: 'variants.product_id',
        variantId: 'variants.id',
        stock: 'MAX(variants.stock_quantity, 0)',
      ),
    ];
    final now = _now();
    final lastId = Sqflite.firstIntValue(
      await txn.rawQuery('SELECT IFNULL(MAX(id), 0) FROM product_batches'),
    );

    for (final (:table, :productId, :variantId, :stock) in sources) {
      final batches =
          'product_batches b WHERE b.product_id = $productId '
          'AND b.variant_id IS $variantId AND b.quantity_left > 0';

      await txn.execute(
        '''
        INSERT INTO product_batches (
          product_id, variant_id, expired_date, received_at, quantity_in,
          quantity_left, buy_price, sell_price, created_at, updated_at
        )
        SELECT $productId, $variantId,
          CASE WHEN LENGTH(TRIM(expired_date)) >= 10
            THEN SUBSTR(TRIM(expired_date), 1, 10) END,
          ?, stock_quantity, stock_quantity, buy_price, sell_price, ?, ?
        FROM $table
        WHERE $stock > 0 AND NOT EXISTS (SELECT 1 FROM $batches)
        ''',
        [now, now, now],
      );

      final different = await txn.rawQuery('''
        SELECT $productId AS product_id, $variantId AS variant_id FROM $table
        WHERE $stock <> (SELECT IFNULL(SUM(b.quantity_left), 0) FROM $batches)
        ''');
      for (final row in different) {
        await _settle(txn, (
          productId: row['product_id'] as int,
          variantId: row['variant_id'] as int?,
        ));
      }

      await txn.execute('''
        UPDATE $table
        SET expired_date = (SELECT MIN(b.expired_date) FROM $batches)
        ''');
    }

    // [_insertBatch] has already copied the prices of its own batches.
    await txn.execute(
      '''
      INSERT OR IGNORE INTO product_batch_units (batch_id, unit_id, selling_price)
      SELECT b.id, u.unit_id, u.selling_price FROM product_batches b
      JOIN product_units u ON u.product_id = b.product_id
      WHERE b.id > ? AND b.variant_id IS NULL
      ''',
      [lastId],
    );
  }

  /// Makes the batches add up to the stock, and keeps the earliest expiry date on
  /// the product. Does nothing while batch stock is off.
  ///
  /// They differ after the stock was changed without a batch: by an import, by
  /// editing a product, or while batch stock was off. Extra pieces become a new
  /// batch, and missing ones come off the earliest expiry date.
  static Future<void> _settle(Transaction txn, StockKey key) async {
    if (!await usesBatches(txn)) return;

    final batches = await txn.rawQuery('''
      SELECT b.id, b.quantity_left FROM product_batches b
      WHERE b.product_id = ? AND IFNULL(b.variant_id, 0) = ? AND b.quantity_left > 0
      ORDER BY $_sellingOrder
      ''', _keyArguments(key));
    // The variants have the stock of a product with variants.
    final product = await txn.query(
      _tableOf(key),
      where: 'id = ?',
      whereArgs: [_idOf(key)],
    );
    final row = product.single;
    final stock = row['has_variant'] == 1 ? 0 : row['stock_quantity'] as int;
    var extra =
        max(0, stock) -
        batches.fold<int>(0, (sum, row) => sum + (row['quantity_left'] as int));

    Future<void> setLeft(int batchId, int quantity) => txn.update(
      'product_batches',
      {'quantity_left': quantity, 'updated_at': _now()},
      where: 'id = ?',
      whereArgs: [batchId],
    );

    if (extra > 0) {
      final date = (row['expired_date'] as String?)?.trim() ?? '';
      final batchId = await _insertBatch(
        txn,
        key,
        extra,
        expiredDate: date.length < 10 ? null : date.substring(0, 10),
      );
      await setLeft(batchId, extra);
    }
    for (final batch in batches) {
      if (extra >= 0) break;
      final left = batch['quantity_left'] as int;
      final taken = min(left, -extra);
      await setLeft(batch['id'] as int, left - taken);
      extra += taken;
    }

    await txn.rawUpdate(
      '''
      UPDATE ${_tableOf(key)} SET expired_date = (
        SELECT MIN(expired_date) FROM product_batches
        WHERE $_isKey AND quantity_left > 0
      ) WHERE id = ?
      ''',
      [..._keyArguments(key), _idOf(key)],
    );
  }
}
