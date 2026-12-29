import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:sqflite/sqflite.dart';

class PurchaseRepository {
  static const _select = '''
    SELECT
      pu.*,
      s.name AS supplier_name,
      (
        SELECT SUM(COALESCE(pp.purchase_qty, pp.quantity))
        FROM purchase_products pp
        WHERE pp.purchase_id = pu.id
      ) AS total_quantity
    FROM purchases pu
    LEFT JOIN suppliers s ON s.id = pu.supplier_id
  ''';

  Future<List<Purchase>> findAll() async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery(
      '$_select ORDER BY pu.created_at DESC, pu.id DESC',
    );
    return maps.map((map) => Purchase.fromMap(map)).toList();
  }

  Future<List<PurchaseProduct>> findProductsByPurchaseId(int purchaseId) async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery(
      '''
      SELECT
        pp.*,
        p.name AS product_name,
        v.name AS variant_name,
        u.name AS unit_name,
        b.name AS base_unit_name
      FROM purchase_products pp
      LEFT JOIN products p ON p.id = pp.product_id
      LEFT JOIN variants v ON v.id = pp.variant_id
      LEFT JOIN units u ON u.id = pp.purchase_unit_id
      LEFT JOIN units b ON b.id = p.base_unit_id
      WHERE pp.purchase_id = ?
      ORDER BY pp.id ASC
      ''',
      [purchaseId],
    );

    return maps.map((map) => PurchaseProduct.fromMap(map)).toList();
  }

  /// The unit a product was bought in the last time, or null.
  Future<int?> findLastUnitId(int productId) async {
    final db = await DBProvider.instance.database;
    final rows = await db.query(
      'purchase_products',
      columns: ['purchase_unit_id'],
      where: 'product_id = ? AND purchase_unit_id IS NOT NULL',
      whereArgs: [productId],
      orderBy: 'id DESC',
      limit: 1,
    );
    return rows.firstOrNull?['purchase_unit_id'] as int?;
  }

  Future<int> savePurchaseWithProducts(
    Purchase purchase,
    List<PurchaseProduct> products,
  ) async {
    final db = await DBProvider.instance.database;
    return db.transaction((txn) async {
      final purchaseId = await txn.insert('purchases', purchase.toMap());
      for (final item in products) {
        final itemMap = item.toMap();
        itemMap['purchase_id'] = purchaseId;
        await txn.insert('purchase_products', itemMap);
      }
      await CashRegisterRepository.record(
        txn,
        RegisterMovementType.purchase,
        amount: -purchase.paidAmount,
        paymentId: purchase.paymentId,
        date: purchase.createdAt,
        purchaseId: purchaseId,
      );
      return purchaseId;
    });
  }

  Future<Purchase?> findById(int id) async {
    final db = await DBProvider.instance.database;
    final maps = await db.rawQuery('$_select WHERE pu.id = ?', [id]);
    if (maps.isEmpty) return null;
    return Purchase.fromMap(maps.first);
  }

  Future<List<PurchasePayment>> findPayments(int purchaseId) async {
    final db = await DBProvider.instance.database;
    final maps = await db.query(
      'purchase_payments',
      where: 'purchase_id = ?',
      whereArgs: [purchaseId],
      orderBy: 'created_at, id',
    );
    return maps.map(PurchasePayment.fromMap).toList();
  }

  Future<void> addPayment(PurchasePayment payment) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      final id = await txn.insert('purchase_payments', payment.toMap());
      await _changePaid(txn, payment.purchaseId, payment.amount);
      await CashRegisterRepository.record(
        txn,
        RegisterMovementType.purchase,
        amount: -payment.amount,
        paymentId: payment.paymentId,
        date: payment.createdAt,
        purchaseId: payment.purchaseId,
        purchasePaymentId: id,
      );
    });
  }

  Future<void> deletePayment(PurchasePayment payment) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      await CashRegisterRepository.remove(txn, purchasePaymentId: payment.id);
      final deleted = await txn.delete(
        'purchase_payments',
        where: 'id = ?',
        whereArgs: [payment.id],
      );
      if (deleted == 0) return;
      await _changePaid(txn, payment.purchaseId, -payment.amount);
    });
  }

  Future<void> _changePaid(Transaction txn, int purchaseId, double change) {
    return txn.rawUpdate(
      '''
      UPDATE purchases
      SET
        paid_amount = MAX(0, paid_amount + ?),
        due_amount = MAX(0, total_amount - paid_amount - ?),
        updated_at = ?
      WHERE id = ?
      ''',
      [change, change, DateTime.now().toIso8601String(), purchaseId],
    );
  }

  /// Adds the products to the stock and gives them the prices of the purchase.
  /// Does nothing when that was already done.
  Future<void> completePurchase(int purchaseId) async {
    final db = await DBProvider.instance.database;
    await db.transaction((txn) async {
      final purchases = await txn.query(
        'purchases',
        where: 'id = ?',
        whereArgs: [purchaseId],
        limit: 1,
      );
      if (purchases.isEmpty) {
        throw StateError('Purchase not found');
      }

      final current = Purchase.fromMap(purchases.first);
      if (current.isCompleted) return;

      final items = await txn.query(
        'purchase_products',
        where: 'purchase_id = ?',
        whereArgs: [purchaseId],
      );

      for (final row in items) {
        // Same rule as sales and returns: a variant line changes only the
        // variant.
        final variantId = row['variant_id'] as int?;
        final table = variantId == null ? 'products' : 'variants';
        final now = DateTime.now().toIso8601String();

        // The prices of a unit are for one box, those of the product for one
        // tablet.
        final quantity = row['quantity'] as int;
        final bought = row['purchase_qty'] as int? ?? quantity;
        final isBiggerUnit = bought != quantity;
        final cost = (row['cost_price'] as num).toDouble();

        // A price of 0, for example of free items, keeps the stored price.
        await txn.rawUpdate(
          '''
          UPDATE $table
          SET
            buy_price = COALESCE(NULLIF(?, 0), buy_price),
            sell_price = COALESCE(NULLIF(?, 0), sell_price),
            updated_at = ?
          WHERE id = ?
          ''',
          [
            isBiggerUnit ? cost * bought / quantity : cost,
            isBiggerUnit ? 0 : row['sell_price'],
            now,
            variantId ?? row['product_id'],
          ],
        );
        if (isBiggerUnit) {
          await txn.rawUpdate(
            '''
            UPDATE product_units
            SET
              selling_price = COALESCE(NULLIF(?, 0), selling_price),
              updated_at = ?
            WHERE product_id = ? AND unit_id = ?
            ''',
            [
              row['sell_price'],
              now,
              row['product_id'],
              row['purchase_unit_id'],
            ],
          );
        }
        // After the prices, because a new batch copies them.
        await StockRepository.receive(
          txn,
          (productId: row['product_id'] as int, variantId: variantId),
          quantity: quantity,
          purchaseProductId: row['id'] as int,
          expiredDate: row['expired_date'] as String?,
          batchNumber: row['batch_number'] as String?,
        );
      }

      await txn.update(
        'purchases',
        {'status': 'completed', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [purchaseId],
      );
    });
  }
}
