import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/utils/batch_split.dart';
import 'package:sqflite/sqflite.dart';

/// What an order contains, for showing it in a list.
class OrderSummary {
  const OrderSummary({
    this.items = '',
    this.quantity = 0,
    this.profit = 0,
    this.refunded = 0,
  });

  /// `Tea ×2, Shirt (Red) ×1`, net of returns: `×0` is fully returned.
  final String items;
  final int quantity;

  /// After the discount of the order.
  final double profit;
  final double refunded;
}

typedef OrderEntry = ({Order order, OrderSummary summary});

typedef OrderTotals = ({int count, double amount});

class OrderRepository {
  /// `Shirt (Red) ×2 Box`, for a line `op`.
  static const _itemLabel =
      "$orderLineLabel || ' ×' || op.quantity || IFNULL(' ' || op.unit_name, '')";

  /// What a search looks through. An order has several products, so they need a
  /// query of their own.
  static const _searched = [
    'o.invoice_number',
    'o.customer_name',
    'o.customer_phone',
    '''
      (SELECT GROUP_CONCAT($_itemLabel, ', ')
       FROM order_products op
       LEFT JOIN products p ON p.id = op.product_id
       LEFT JOIN variants v ON v.id = op.variant_id
       WHERE op.order_id = o.id)''',
  ];

  /// Some of the orders, newest first. With [onlyReturnable], only those that
  /// still have products to bring back.
  Future<List<OrderEntry>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
    bool onlyReturnable = false,
  }) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = _where(filter, onlyReturnable);
    final maps = await db.rawQuery(
      '''
      SELECT o.* FROM orders o
      WHERE $where
      ORDER BY $orderTime DESC, o.id DESC
      LIMIT ? OFFSET ?
      ''',
      [...arguments, limit, offset],
    );
    final orders = maps.map((map) => Order.fromMap(map)).toList();
    final summaries = await _findSummaries([
      for (final order in orders) order.id!,
    ]);
    return [
      for (final order in orders)
        (order: order, summary: summaries[order.id] ?? const OrderSummary()),
    ];
  }

  /// The totals of all orders of [filter], by the day in `created_at`.
  Future<Map<String, OrderTotals>> findTotals(
    OrderFilter filter, {
    bool onlyReturnable = false,
  }) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = _where(filter, onlyReturnable);
    final rows = await db.rawQuery('''
      SELECT $orderDay AS day, COUNT(*) AS count, SUM(o.total_price) AS amount
      FROM orders o
      WHERE $where
      GROUP BY day
      ''', arguments);
    return {
      for (final row in rows)
        row['day'] as String: (
          count: row['count'] as int,
          amount: (row['amount'] as num).toDouble(),
        ),
    };
  }

  static (String, List<Object?>) _where(
    OrderFilter filter,
    bool onlyReturnable,
  ) {
    final (where, arguments) = filter.toSql(_searched);
    if (!onlyReturnable) return (where, arguments);
    return (
      '''
      $where AND EXISTS (
        SELECT 1 FROM order_products op
        WHERE op.order_id = o.id AND op.quantity > 0)''',
      arguments,
    );
  }

  Future<Order?> findById(int id) async {
    final db = await DBProvider.instance.database;
    final maps = await db.query('orders', where: 'id = ?', whereArgs: [id]);
    return maps.isEmpty ? null : Order.fromMap(maps.single);
  }

  /// The summaries of these orders by order id.
  Future<Map<int, OrderSummary>> _findSummaries(List<int> orderIds) async {
    final db = await DBProvider.instance.database;
    // Not as arguments, because SQLite allows only 999 of them.
    final ids = orderIds.join(', ');
    final rows = await db.rawQuery('''
      SELECT
        order_id,
        GROUP_CONCAT(label, ', ') AS items,
        SUM(quantity) AS quantity,
        SUM(profit) AS profit,
        SUM(total_refunded_amount) AS refunded
      FROM (
        SELECT
          op.order_id, op.quantity, op.total_refunded_amount,
          $netProfit AS profit,
          $_itemLabel AS label
        FROM order_products op
        JOIN $paidShares s ON s.order_id = op.order_id
        LEFT JOIN products p ON p.id = op.product_id
        LEFT JOIN variants v ON v.id = op.variant_id
        WHERE op.order_id IN ($ids)
        ORDER BY op.id
      )
      GROUP BY order_id
      ''');

    return {
      for (final row in rows)
        row['order_id'] as int: OrderSummary(
          items: row['items'] as String? ?? '',
          quantity: (row['quantity'] as num?)?.toInt() ?? 0,
          profit: (row['profit'] as num?)?.toDouble() ?? 0,
          refunded: (row['refunded'] as num?)?.toDouble() ?? 0,
        ),
    };
  }

  Future<List<OrderProduct>> findProductsByOrderId(int orderId) async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery(
      '''
      SELECT
        op.*, 
        p.name AS product_name,
        v.name AS variant_name
      FROM order_products op
      LEFT JOIN products p ON p.id = op.product_id
      LEFT JOIN variants v ON v.id = op.variant_id
      WHERE op.order_id = ?
      ORDER BY op.id ASC
      ''',
      [orderId],
    );

    return maps.map((map) => OrderProduct.fromMap(map)).toList();
  }

  Future<int> insert(Order order) async {
    final db = await DBProvider.instance.database;
    return await db.insert('orders', order.toMap());
  }

  Future<int> insertOrderProduct(OrderProduct orderProduct, int orderId) async {
    final db = await DBProvider.instance.database;
    final data = orderProduct.toMap();
    data['order_id'] = orderId;
    return await db.insert('order_products', data);
  }

  /// Saves a sale of the lines of a cart, takes them out of the stock and counts
  /// the money in the open cash register.
  ///
  /// With batch stock a line that uses two prices becomes two sale lines. Throws
  /// a [StockChangedException] when the batches no longer give the subtotal that
  /// the customer was shown.
  Future<int> saveOrderWithProducts(
    Order order,
    List<OrderProduct> products,
  ) async {
    final db = await DBProvider.instance.database;
    return await db.transaction((txn) async {
      final parts = await _splitLines(txn, order, products);
      final orderId = await txn.insert('orders', order.toMap());
      for (final (:line, :takes) in parts) {
        final lineId = await txn.insert('order_products', {
          ...line.toMap(),
          'order_id': orderId,
        });
        await StockRepository.sell(
          txn,
          (productId: line.productId, variantId: line.variantId),
          quantity: line.baseQuantity,
          takes: takes,
          orderProductId: lineId,
        );
      }
      await CashRegisterRepository.record(
        txn,
        RegisterMovementType.sale,
        amount: order.totalPrice,
        paymentId: order.paymentId,
        date: order.createdAt,
        orderId: orderId,
      );
      return orderId;
    });
  }

  static Future<List<SoldPart>> _splitLines(
    Transaction txn,
    Order order,
    List<OrderProduct> products,
  ) async {
    if (!await StockRepository.usesBatches(txn)) {
      return [for (final line in products) (line: line, takes: const {})];
    }

    final batches = await StockRepository.findBatchesIn(txn);
    final split = splitByBatch(
      products,
      (productId, variantId) => batches.where(
        (batch) => batch.productId == productId && batch.variantId == variantId,
      ),
      today: DateTime.now(),
    );
    if (!split.isComplete || (split.total - order.subTotal).abs() > 0.01) {
      throw const StockChangedException();
    }
    return split.parts.expand((parts) => parts).toList();
  }
}
