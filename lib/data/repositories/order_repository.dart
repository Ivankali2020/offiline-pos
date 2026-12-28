import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';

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

class OrderRepository {
  Future<List<Order>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'orders', // Seed rows have a space where the app writes a `T`.
      orderBy: "replace(created_at, 'T', ' ') DESC, id DESC",
    );
    return maps.map((map) => Order.fromMap(map)).toList();
  }

  /// Summaries of all orders by order id.
  Future<Map<int, OrderSummary>> findSummaries() async {
    final db = await DBProvider.instance.database;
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
          TRIM(p.name) || IFNULL(' (' || TRIM(v.name) || ')', '') || ' ×' || op.quantity
            || IFNULL(' ' || op.unit_name, '') AS label
        FROM order_products op
        JOIN $paidShares s ON s.order_id = op.order_id
        LEFT JOIN products p ON p.id = op.product_id
        LEFT JOIN variants v ON v.id = op.variant_id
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

  Future<int> saveOrderWithProducts(
    Order order,
    List<OrderProduct> products,
  ) async {
    final db = await DBProvider.instance.database;
    return await db.transaction((txn) async {
      final orderId = await txn.insert('orders', order.toMap());
      for (final item in products) {
        final itemMap = item.toMap();
        itemMap['order_id'] = orderId;
        await txn.insert('order_products', itemMap);

        // Reduce stock quantity
        if (item.variantId != null) {
          await txn.rawUpdate(
            'UPDATE variants SET stock_quantity = MAX(0, stock_quantity - ?) WHERE id = ?',
            [item.baseQuantity, item.variantId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE products SET stock_quantity = MAX(0, stock_quantity - ?) WHERE id = ?',
            [item.baseQuantity, item.productId],
          );
        }
      }
      return orderId;
    });
  }
}
