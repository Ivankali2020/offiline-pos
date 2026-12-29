import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/refund_terms.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:sqflite/sqflite.dart';

class OrderReturnRepository {
  /// Returns with what is known from their order and their products.
  static const _select = '''
    SELECT
      r.*,
      o.invoice_number AS original_invoice_number,
      o.customer_name,
      SUM(rp.quantity) AS quantity,
      SUM(CASE WHEN rp.is_restocked = 1 THEN rp.quantity ELSE 0 END)
        AS restocked_quantity
    FROM order_returns r
    LEFT JOIN orders o ON o.id = r.order_id
    LEFT JOIN order_return_products rp ON rp.order_return_id = r.id
  ''';

  Future<List<OrderReturn>> getOrderReturns() async {
    final db = await DBProvider.instance.database;
    final results = await db.rawQuery(
      '$_select GROUP BY r.id ORDER BY r.created_at DESC',
    );
    return results.map((map) => OrderReturn.fromMap(map)).toList();
  }

  Future<OrderReturn?> getOrderReturn(int id) async {
    final db = await DBProvider.instance.database;
    final results = await db.rawQuery(
      '$_select WHERE r.id = ? GROUP BY r.id',
      [id],
    );

    if (results.isEmpty) return null;

    final returnProductsResult = await db.rawQuery('''
      SELECT orp.*, p.name as product_name, v.name as variant_name, op.unit_name
      FROM order_return_products orp
      LEFT JOIN order_products op ON orp.order_product_id = op.id
      LEFT JOIN products p ON op.product_id = p.id
      LEFT JOIN variants v ON op.variant_id = v.id
      WHERE orp.order_return_id = ?
    ''', [id]);

    final returnProducts = returnProductsResult.map((map) => OrderReturnProduct.fromMap(map)).toList();

    return OrderReturn.fromMap(results.first, returnProducts: returnProducts);
  }

  Future<RefundTerms> findRefundTerms(int orderId) async =>
      _findRefundTerms(await DBProvider.instance.database, orderId);

  static Future<RefundTerms> _findRefundTerms(
    DatabaseExecutor db,
    int orderId,
  ) async {
    final rows = await db.rawQuery(
      'SELECT paid_share, remaining FROM $paidShares WHERE order_id = ?',
      [orderId],
    );
    return RefundTerms(
      paidShare: (rows.single['paid_share'] as num).toDouble(),
      remaining: (rows.single['remaining'] as num).toDouble(),
    );
  }

  /// Sets the refund of each product from what the order says now. Fails when
  /// more would come back than the customer still has.
  static Future<List<OrderReturnProduct>> _setRefunds(
    DatabaseExecutor db,
    int orderId,
    List<OrderReturnProduct> products,
  ) async {
    final rows = await db.query(
      'order_products',
      columns: ['id', 'price', 'quantity'],
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    final prices = {
      for (final row in rows) row['id'] as int: (row['price'] as num).toDouble(),
    };
    final quantities = {
      for (final row in rows) row['id'] as int: row['quantity'] as int,
    };

    var fullPrice = 0.0;
    for (final product in products) {
      final id = product.orderProductId;
      final left = (quantities[id] ?? 0) - product.quantity;
      if (left < 0) {
        throw StateError('Order product $id has too few pieces to return');
      }
      quantities[id] = left;
      fullPrice += prices[id]! * product.quantity;
    }

    final terms = await _findRefundTerms(db, orderId);
    final share = terms.shareOf(fullPrice);
    return [
      for (final product in products)
        product.withRefund(prices[product.orderProductId]! * share),
    ];
  }

  /// What [quantity] of a sold line is in the stock. The line knows how many
  /// base units its unit had when it was sold.
  static int _inStock(int quantity, Map<String, Object?> orderProduct) =>
      (quantity * (orderProduct['conversion_rate'] as num)).round();

  /// Saves a return. The refunds are worked out here, so those of [products]
  /// are ignored.
  Future<OrderReturn> createOrderReturn(
    OrderReturn orderReturn,
    List<OrderReturnProduct> products,
  ) async {
    final db = await DBProvider.instance.database;
    return await db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();
      final returnProducts = await _setRefunds(
        txn,
        orderReturn.orderId,
        products,
      );
      final totalRefund = returnProducts.fold(
        0.0,
        (sum, item) => sum + item.totalRefundAmount,
      );

      final existing = await txn.query('order_returns', where: 'invoice_number = ?', whereArgs: [orderReturn.invoiceNumber]);
      String finalInvoiceNumber = orderReturn.invoiceNumber;
      if (existing.isNotEmpty) {
         finalInvoiceNumber = '${orderReturn.invoiceNumber}-${DateTime.now().millisecondsSinceEpoch}';
      }

      final map = orderReturn.toMap();
      map.remove('id');
      map['created_at'] = now;
      map['updated_at'] = now;
      map['total_refund_amount'] = totalRefund;
      map['invoice_number'] = finalInvoiceNumber;

      final orderRes = await txn.query('orders', where: 'id = ?', whereArgs: [orderReturn.orderId]);
      final paymentId = orderReturn.paymentId ?? orderRes.firstOrNull?['payment_id'] as int?;
      map['payment_id'] = paymentId;

      final id = await txn.insert('order_returns', map);
      await CashRegisterRepository.record(
        txn,
        RegisterMovementType.refund,
        amount: -totalRefund,
        paymentId: paymentId,
        orderId: orderReturn.orderId,
        orderReturnId: id,
      );

      // Adjust parent order totals: subtract total refund from order.total_price
      if (orderRes.isNotEmpty) {
        final currentOrderTotal = (orderRes.first['total_price'] as num?)?.toDouble() ?? 0.0;
        final updatedOrderTotal = (currentOrderTotal - totalRefund) < 0 ? 0.0 : (currentOrderTotal - totalRefund);
        await txn.update(
          'orders',
          {
            'total_price': updatedOrderTotal,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [orderReturn.orderId],
        );
      }

      for (var product in returnProducts) {
        final opResult = await txn.query(
          'order_products',
          where: 'id = ?',
          whereArgs: [product.orderProductId],
        );

        if (opResult.isNotEmpty) {
          final opFirst = opResult.first;
          final currentQty = (opFirst['quantity'] as num?)?.toInt() ?? 0;
          final newQty = currentQty - product.quantity;

          final opPrice = (opFirst['price'] as num?)?.toDouble() ?? 0.0;
          final opBuyPrice = (opFirst['original_buy_price'] as num?)?.toDouble() ?? 0.0;
          final unitProfit = opPrice - opBuyPrice;
          final newProfit = unitProfit * (newQty < 0 ? 0 : newQty);

          await txn.update(
            'order_products',
            {
              'quantity': newQty < 0 ? 0 : newQty,
              'total_refunded_amount': ((opFirst['total_refunded_amount'] as num?)?.toDouble() ?? 0.0) + product.totalRefundAmount,
              'profit': newProfit,
              'updated_at': now,
            },
            where: 'id = ?',
            whereArgs: [product.orderProductId],
          );
        }

        final productMap = product.toMap();
        productMap.remove('id');
        productMap['order_return_id'] = id;
        productMap['created_at'] = now;
        productMap['updated_at'] = now;
        await txn.insert('order_return_products', productMap);

        if (product.isRestocked) {
           final opResult = await txn.query('order_products', where: 'id = ?', whereArgs: [product.orderProductId]);
           if (opResult.isNotEmpty) {
             final productId = opResult.first['product_id'] as int;
             final variantId = opResult.first['variant_id'] as int?;
             await StockRepository.restock(
               txn,
               (productId: productId, variantId: variantId),
               quantity: _inStock(product.quantity, opResult.first),
               orderProductId: product.orderProductId,
               orderReturnId: id,
             );
           }
        }
      }

      return OrderReturn(
        id: id,
        invoiceNumber: finalInvoiceNumber,
        orderId: orderReturn.orderId,
        sellerId: orderReturn.sellerId,
        totalRefundAmount: totalRefund,
        restockingDecision: orderReturn.restockingDecision,
        paymentSlip: orderReturn.paymentSlip,
        paymentId: paymentId,
        createdAt: DateTime.parse(now),
        updatedAt: DateTime.parse(now),
        returnProducts: returnProducts,
      );
    });
  }

  Future<void> deleteOrderReturn(int id) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await CashRegisterRepository.remove(txn, orderReturnId: id);

      // Revert restocked products
      final returnProducts = await txn.query('order_return_products', where: 'order_return_id = ?', whereArgs: [id]);
      for (var rp in returnProducts) {
         final opResult = await txn.query('order_products', where: 'id = ?', whereArgs: [rp['order_product_id']]);
         if (opResult.isNotEmpty) {
            final opFirst = opResult.first;
            final currentQty = (opFirst['quantity'] as num?)?.toInt() ?? 0;
            final qty = rp['quantity'] as int;

            final opPrice = (opFirst['price'] as num?)?.toDouble() ?? 0.0;
            final opBuyPrice = (opFirst['original_buy_price'] as num?)?.toDouble() ?? 0.0;
            final unitProfit = opPrice - opBuyPrice;
            final newProfit = unitProfit * (currentQty + qty);

            await txn.update(
              'order_products',
              {
                'quantity': currentQty + qty,
                'total_refunded_amount': ((opFirst['total_refunded_amount'] as num?)?.toDouble() ?? 0.0) - ((rp['total_refund_amount'] as num?)?.toDouble() ?? 0.0),
                'profit': newProfit,
                'updated_at': DateTime.now().toIso8601String(),
              },
              where: 'id = ?',
              whereArgs: [rp['order_product_id']],
            );
         }

         if (rp['is_restocked'] == 1) {
            if (opResult.isNotEmpty) {
              final productId = opResult.first['product_id'] as int;
              final variantId = opResult.first['variant_id'] as int?;
              await StockRepository.undoRestock(
                txn,
                (productId: productId, variantId: variantId),
                quantity: _inStock(rp['quantity'] as int, opResult.first),
                orderProductId: rp['order_product_id'] as int,
                orderReturnId: id,
              );
            }
         }
      }
      
      await txn.delete('order_return_products', where: 'order_return_id = ?', whereArgs: [id]);
      // Restore parent order totals: add back the refund amount
      final orRow = await txn.query('order_returns', where: 'id = ?', whereArgs: [id]);
      if (orRow.isNotEmpty) {
        final orderId = orRow.first['order_id'] as int?;
        final refundAmount = (orRow.first['total_refund_amount'] as num?)?.toDouble() ?? 0.0;
        if (orderId != null && refundAmount != 0.0) {
          final orderRes = await txn.query('orders', where: 'id = ?', whereArgs: [orderId]);
          if (orderRes.isNotEmpty) {
            final currentOrderTotal = (orderRes.first['total_price'] as num?)?.toDouble() ?? 0.0;
            final updatedOrderTotal = currentOrderTotal + refundAmount;
            await txn.update(
              'orders',
              {
                'total_price': updatedOrderTotal,
                'updated_at': DateTime.now().toIso8601String(),
              },
              where: 'id = ?',
              whereArgs: [orderId],
            );
          }
        }
      }

      await txn.delete('order_returns', where: 'id = ?', whereArgs: [id]);
    });
  }
}
