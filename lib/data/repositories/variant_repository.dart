import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/stock_movement.dart';
import 'package:abpos/models/variant.dart';
import 'package:sqflite/sqflite.dart';

/// Thrown when removing variants that sales or purchases still point to.
class VariantInUseException implements Exception {
  const VariantInUseException(this.variants);

  final List<Variant> variants;

  String get names => variants.map((v) => v.name ?? v.sku ?? '-').join(', ');

  @override
  String toString() => 'Variants in use: $names';
}

class VariantRepository {
  Future<List<Variant>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.query('variants', orderBy: 'name ASC');
    return maps.map((map) => Variant.fromMap(map)).toList();
  }

  Future<List<Variant>> findByProductId(int productId) async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'variants',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Variant.fromMap(map)).toList();
  }

  /// Makes the stored variants of [productId] match [variants].
  ///
  /// Existing rows are updated in place so their ids stay valid for the orders
  /// and purchases that reference them. Nothing is changed when a removed
  /// variant is still referenced; [VariantInUseException] is thrown instead.
  Future<void> syncForProduct(int productId, List<Variant> variants) async {
    final db = await DBProvider.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'variants',
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      final existing = rows.map(Variant.fromMap).toList();
      final existingById = {
        for (final variant in existing) variant.id: variant,
      };
      final keptIds = variants.map((v) => v.id).toSet();
      final removed = existing.where((v) => !keptIds.contains(v.id)).toList();

      final inUse = <Variant>[];
      for (final variant in removed) {
        if (await _hasHistory(txn, variant.id!)) inUse.add(variant);
      }
      if (inUse.isNotEmpty) throw VariantInUseException(inUse);

      for (final variant in removed) {
        await txn.delete('variants', where: 'id = ?', whereArgs: [variant.id]);
      }

      for (final variant in variants) {
        final data = variant.toMap()
          ..remove('id')
          ..remove('created_at')
          ..['product_id'] = productId
          ..['updated_at'] = now;

        final old = existingById[variant.id];
        final int id;
        if (old != null) {
          id = old.id!;
          await txn.update('variants', data, where: 'id = ?', whereArgs: [id]);
          await StockRepository.updateBatchPrices(
            txn,
            (productId: productId, variantId: id),
            buyPrice: variant.buyPrice == old.buyPrice
                ? null
                : variant.buyPrice,
            sellPrice: variant.sellPrice == old.sellPrice
                ? null
                : variant.sellPrice,
          );
        } else {
          id = await txn.insert('variants', {...data, 'created_at': now});
        }
        await StockRepository.recordSaved(
          txn,
          (productId: productId, variantId: id),
          before: old?.stockQuantity ?? 0,
          type: old == null
              ? StockMovementType.opening
              : StockMovementType.adjust,
        );
      }
    });
  }

  Future<bool> _hasHistory(DatabaseExecutor db, int variantId) async {
    final rows = await db.rawQuery(
      '''
      SELECT 1 FROM order_products WHERE variant_id = ?
      UNION ALL
      SELECT 1 FROM purchase_products WHERE variant_id = ?
      LIMIT 1
      ''',
      [variantId, variantId],
    );
    return rows.isNotEmpty;
  }
}
