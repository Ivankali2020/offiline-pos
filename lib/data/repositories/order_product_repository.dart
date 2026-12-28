import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/order_product.dart';

class OrderProductRepository {
  /// Everything that was sold, newest order first.
  Future<List<OrderProduct>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery('''
      SELECT
        op.*,
        p.name AS product_name,
        v.name AS variant_name,
        o.invoice_number,
        o.created_at AS ordered_at
      FROM order_products op
      LEFT JOIN products p ON p.id = op.product_id
      LEFT JOIN variants v ON v.id = op.variant_id
      LEFT JOIN orders o ON o.id = op.order_id
      ORDER BY o.created_at DESC, op.id
      ''');
    return maps.map((map) => OrderProduct.fromMap(map)).toList();
  }
}
