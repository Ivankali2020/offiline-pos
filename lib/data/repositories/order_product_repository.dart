import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/paid_shares.dart';
import 'package:abpos/models/order_product.dart';

/// Both amounts are after the discounts of the orders.
typedef SoldTotals = ({int quantity, double amount, double profit});

class OrderProductRepository {
  static const _searched = [orderLineLabel, 'o.invoice_number'];

  static const _names = '''
    LEFT JOIN products p ON p.id = op.product_id
    LEFT JOIN variants v ON v.id = op.variant_id
  ''';

  static const _newestFirst = '$orderTime DESC, o.id DESC, op.id';

  /// Some of the products that were sold, newest order first.
  Future<List<OrderProduct>> findPage(
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = filter.toSql(_searched);
    // Finds the lines first, so that the paid shares are only worked out for
    // them. CROSS JOIN makes SQLite start with the orders, which are sorted.
    final maps = await db.rawQuery(
      '''
      SELECT
        op.*,
        p.name AS product_name,
        v.name AS variant_name,
        o.invoice_number,
        o.created_at AS ordered_at,
        s.paid_share
      FROM order_products op
      JOIN orders o ON o.id = op.order_id
      JOIN $paidShares s ON s.order_id = o.id
      $_names
      WHERE op.id IN (
        SELECT op.id
        FROM orders o
        CROSS JOIN order_products op ON op.order_id = o.id
        $_names
        WHERE $where
        ORDER BY $_newestFirst
        LIMIT ? OFFSET ?
      )
      ORDER BY $_newestFirst
      ''',
      [...arguments, limit, offset],
    );
    return maps.map((map) => OrderProduct.fromMap(map)).toList();
  }

  /// The totals of everything in [filter], by the day in `created_at` of the
  /// order.
  Future<Map<String, SoldTotals>> findTotals(OrderFilter filter) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = filter.toSql(_searched);
    final rows = await db.rawQuery('''
      SELECT
        $orderDay AS day,
        SUM(op.quantity) AS quantity,
        SUM(op.price * op.quantity * s.paid_share) AS amount,
        SUM($netProfit) AS profit
      FROM order_products op
      JOIN orders o ON o.id = op.order_id
      JOIN $paidShares s ON s.order_id = o.id
      $_names
      WHERE $where
      GROUP BY day
      ''', arguments);
    return {
      for (final row in rows)
        row['day'] as String: (
          quantity: row['quantity'] as int,
          amount: (row['amount'] as num).toDouble(),
          profit: (row['profit'] as num).toDouble(),
        ),
    };
  }
}
