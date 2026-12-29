import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/local/pos_schema.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens an empty database with everything that orders need: a seller, and the
/// products Tea (1) and Shirt (2), the second with the variant Red (1).
Future<Database> openOrderTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(singleInstance: false),
  );
  for (final script in [
    createSellerTable,
    createCategoryTable,
    createBrandTable,
    createSupplierTable,
    createPaymentTable,
    createPaymentAccountTable,
    createUnitTable,
    createProductTable,
    createVariantTable,
    createOrderTable,
    createOrderProductTable,
    createOrderReturnTable,
    ...createOrderIndexes,
  ]) {
    await db.execute(script);
  }
  await db.insert('sellers', {'id': 1, 'name': 'Shop'});
  await db.insert('products', {'id': 1, 'seller_id': 1, 'name': 'Tea'});
  await db.insert('products', {'id': 2, 'seller_id': 1, 'name': 'Shirt'});
  await db.insert('variants', {'id': 1, 'product_id': 2, 'name': 'Red'});
  await DBProvider.instance.setTestDatabase(db);
  return db;
}

/// Stores an order of [quantity] pieces that cost 100 and were bought for 60.
Future<void> insertOrder(
  Database db,
  int id,
  String createdAt, {
  int quantity = 1,
  double discount = 0,
  bool isShirt = false,
  String? customer,
}) async {
  await db.insert('orders', {
    'id': id,
    'invoice_number': 'INV-$id',
    'seller_id': 1,
    'customer_name': customer,
    'status': 'completed',
    'sub_total': 100.0 * quantity,
    'total_price': 100.0 * quantity - discount,
    'created_at': createdAt,
  });
  await db.insert('order_products', {
    'order_id': id,
    'product_id': isShirt ? 2 : 1,
    'variant_id': isShirt ? 1 : null,
    'price': 100.0,
    'original_buy_price': 60.0,
    'quantity': quantity,
    'profit': 40.0 * quantity,
  });
}
