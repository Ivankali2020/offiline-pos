import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/local/pos_schema.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/product_unit_repository.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The payment methods of [openShopTestDatabase].
const cash = 1, kbzPay = 2;

/// The units of [openShopTestDatabase].
const tablet = 1, strip = 2, box = 3;

/// Opens an empty shop with the tables and indexes of the app.
Future<Database> openShopTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      singleInstance: false,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        for (final script in [...createTables, ...createIndexes]) {
          await db.execute(script);
        }
      },
    ),
  );
  await db.insert('sellers', {'name': 'Shop'});
  await db.insert('settings', {'store_name': 'Shop'});
  await db.insert('payments', {
    'name': 'Cash',
    'is_published': 1,
    'is_cash': 1,
  });
  await db.insert('payments', {'name': 'KBZPay', 'is_published': 1});
  for (final name in ['Tablet', 'Strip', 'Box']) {
    await db.insert('units', {'name': name});
  }
  await DBProvider.instance.setTestDatabase(db);
  return db;
}

Product biogesic({
  int? id,
  int stock = 24,
  double buyPrice = 100,
  double sellPrice = 150,
  String? expiredDate = '2099-03-31',
  int baseUnitId = tablet,
}) => Product(
  id: id,
  sellerId: 1,
  name: 'Biogesic',
  stockQuantity: stock,
  stockThreshold: 0,
  buyPrice: buyPrice,
  sellPrice: sellPrice,
  hasVariant: false,
  isActive: true,
  expiredDate: expiredDate,
  baseUnitId: baseUnitId,
);

/// 24 tablets that were bought for 100. A strip of 10 costs 1,300.
Future<int> addBiogesic({
  int stock = 24,
  String? expiredDate = '2099-03-31',
}) async {
  final id = await ProductRepository().insert(
    biogesic(stock: stock, expiredDate: expiredDate),
  );
  await ProductUnitRepository().replaceForProduct(id, [
    ProductUnit(
      productId: id,
      unitId: strip,
      conversionRate: 10,
      sellingPrice: 1300,
    ),
  ]);
  return id;
}

/// Buys strips for [cost] each that sell for [price], and adds them to the stock.
/// Returns the purchase.
Future<int> buyStrips(
  int productId,
  int strips, {
  double cost = 1200,
  double price = 1500,
  String? expiredDate = '2099-12-31',
}) async {
  final id = await PurchaseRepository().savePurchaseWithProducts(
    Purchase(
      invoiceNumber: 'PUR-${DateTime.now().microsecondsSinceEpoch}',
      sellerId: 1,
      totalAmount: cost * strips,
      paidAmount: 0,
      dueAmount: cost * strips,
      status: 'pending',
    ),
    [
      PurchaseProduct(
        purchaseId: 0,
        productId: productId,
        quantity: strips * 10,
        costPrice: cost,
        sellPrice: price,
        totalCost: cost * strips,
        purchaseUnitId: strip,
        purchaseQty: strips,
        expiredDate: expiredDate,
      ),
    ],
  );
  await PurchaseRepository().completePurchase(id);
  return id;
}

OrderProduct cartLine(
  int productId, {
  int? variantId,
  int quantity = 1,
  double price = 1300,
  double buyPrice = 1000,
  String? unit = 'Strip',
  double size = 10,
}) => OrderProduct(
  orderId: 0,
  productId: productId,
  variantId: variantId,
  price: price,
  discountPrice: price,
  discount: 0,
  quantity: quantity,
  profit: (price - buyPrice) * quantity,
  originalBuyPrice: buyPrice,
  originalPrice: price,
  totalRefundedAmount: 0,
  unitName: unit,
  conversionRate: size,
);

/// Saves a sale. [subTotal] is what the customer was shown.
Future<int> sell(
  List<OrderProduct> lines, {
  double? subTotal,
  int paymentId = cash,
  DateTime? date,
}) {
  final total =
      subTotal ??
      lines.fold<double>(0, (sum, line) => sum + line.price * line.quantity);
  return OrderRepository().saveOrderWithProducts(
    Order(
      invoiceNumber: 'INV-${DateTime.now().microsecondsSinceEpoch}',
      sellerId: 1,
      status: 'completed',
      subTotal: total,
      deliveryFees: 0,
      totalPrice: total,
      paymentId: paymentId,
      tax: 0,
      taxPrice: 0,
      givenAmount: total,
      changeAmount: 0,
      createdAt: (date ?? DateTime.now()).toIso8601String(),
    ),
    lines,
  );
}
