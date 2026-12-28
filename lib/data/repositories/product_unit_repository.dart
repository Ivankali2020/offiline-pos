import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/models/product_unit.dart';

/// Why the base unit of a product must stay as it is.
enum BaseUnitBlock {
  /// Sale or purchase lines count in it, and a return would restore the wrong
  /// stock.
  used,

  /// A purchase that is not in stock yet was typed in the old unit.
  waitingPurchase,
}

class ProductUnitRepository {
  /// The units bigger than the base unit, of all products, smallest first.
  Future<List<ProductUnit>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery('''
      SELECT pu.*, u.name AS unit_name
      FROM product_units pu
      JOIN units u ON u.id = pu.unit_id
      ORDER BY pu.conversion_rate ASC, u.name ASC
    ''');
    return maps.map(ProductUnit.fromMap).toList();
  }

  /// Makes [units] the stored units of the product. Nothing points to these
  /// rows, because sale and purchase lines keep their own copy.
  Future<void> replaceForProduct(int productId, List<ProductUnit> units) async {
    final db = await DBProvider.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'product_units',
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      for (final unit in units) {
        await txn.insert('product_units', {
          ...unit.toMap(),
          'product_id': productId,
          'created_at': unit.createdAt ?? now,
          'updated_at': now,
        });
      }
    });
  }

  /// Null when the base unit can be changed.
  Future<BaseUnitBlock?> findBaseUnitBlock(int productId) async {
    final db = await DBProvider.instance.database;
    final used = await db.rawQuery(
      '''
      SELECT 1 FROM order_products
      WHERE product_id = ? AND unit_name IS NOT NULL
      UNION ALL
      SELECT 1 FROM purchase_products
      WHERE product_id = ? AND purchase_unit_id IS NOT NULL
      LIMIT 1
      ''',
      [productId, productId],
    );
    if (used.isNotEmpty) return BaseUnitBlock.used;

    final waiting = await db.rawQuery(
      '''
      SELECT 1 FROM purchase_products pp
      JOIN purchases p ON p.id = pp.purchase_id
      WHERE pp.product_id = ? AND LOWER(TRIM(p.status)) != 'completed'
      LIMIT 1
      ''',
      [productId],
    );
    return waiting.isEmpty ? null : BaseUnitBlock.waitingPurchase;
  }
}
