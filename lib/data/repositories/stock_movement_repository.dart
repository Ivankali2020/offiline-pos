import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/models/stock_movement.dart';

/// Whose movements a list shows, and why the stock changed. Without a
/// `variantId` those of all variants.
typedef StockMovementScope = ({
  int productId,
  int? variantId,
  List<StockMovementType> types,
});

/// What came in and what went out, both above 0 and in base units.
typedef StockTotals = ({int stockIn, int stockOut});

/// Reads the movements. `StockRepository` writes them.
class StockMovementRepository {
  /// The condition for a movement `m`. Only the dates of [filter] count.
  static (String, List<Object?>) _toSql(
    StockMovementScope scope,
    OrderFilter filter,
  ) {
    final (days, arguments) = filter.toSql(const [], time: 'm.created_at');
    final types = List.filled(scope.types.length, '?').join(', ');
    return (
      [
        'm.product_id = ?',
        if (scope.variantId != null) 'm.variant_id = ?',
        'm.type IN ($types)',
        days,
      ].join(' AND '),
      [
        scope.productId,
        ?scope.variantId,
        for (final type in scope.types) type.value,
        ...arguments,
      ],
    );
  }

  /// Some of the movements, newest first.
  Future<List<StockMovement>> findPage(
    StockMovementScope scope,
    OrderFilter filter, {
    required int limit,
    int offset = 0,
  }) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = _toSql(scope, filter);
    final maps = await db.rawQuery(
      '''
      SELECT
        m.*,
        op.order_id,
        pp.purchase_id,
        IFNULL(o.invoice_number, p.invoice_number) AS invoice_number,
        v.name AS variant_name,
        b.expired_date
      FROM stock_movements m
      LEFT JOIN order_products op ON op.id = m.order_product_id
      LEFT JOIN orders o ON o.id = op.order_id
      LEFT JOIN purchase_products pp ON pp.id = m.purchase_product_id
      LEFT JOIN purchases p ON p.id = pp.purchase_id
      LEFT JOIN variants v ON v.id = m.variant_id
      LEFT JOIN product_batches b ON b.id = m.batch_id
      WHERE $where
      ORDER BY m.id DESC
      LIMIT ? OFFSET ?
      ''',
      [...arguments, limit, offset],
    );
    return maps.map(StockMovement.fromMap).toList();
  }

  /// The totals of all movements in [filter], by the day they were made.
  Future<Map<String, StockTotals>> findTotals(
    StockMovementScope scope,
    OrderFilter filter,
  ) async {
    final db = await DBProvider.instance.database;
    final (where, arguments) = _toSql(scope, filter);
    final rows = await db.rawQuery('''
      SELECT
        substr(m.created_at, 1, 10) AS day,
        SUM(MAX(m.quantity, 0)) AS stock_in,
        SUM(MAX(-m.quantity, 0)) AS stock_out
      FROM stock_movements m
      WHERE $where
      GROUP BY day
      ''', arguments);
    return {
      for (final row in rows)
        row['day'] as String: (
          stockIn: row['stock_in'] as int,
          stockOut: row['stock_out'] as int,
        ),
    };
  }
}
