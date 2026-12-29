import 'package:abpos/controllers/cart_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../shop_test_database.dart';

void main() {
  late ProductController products;
  late CartController cart;

  setUp(() async {
    await openShopTestDatabase();
    Get.put(SettingsController());
    products = Get.put(ProductController());
    cart = Get.put(CartController());
  });
  tearDown(() async {
    Get.reset();
    await DBProvider.instance.close();
  });

  Future<int> checkout() => sell(cart.items, subTotal: cart.subTotal);

  test('a cart line shows each price, and is sold like that', () async {
    final id = await addBiogesic();
    await StockRepository().setBatchStock(true);
    await buyStrips(id, 10);
    await products.loadProducts();

    final product = products.products.single;
    expect(products.priceLabel(product), contains('150'));
    final units = products.unitsToSell(product);
    expect(units.map((unit) => unit.sellingPrice), [150, 1300]);

    cart.addProduct(product, unit: units.last);
    expect(cart.maxQuantity(cart.items.single), 12);
    cart.setQuantity(0, 4);
    expect(cart.items, hasLength(1));
    expect(cart.saleLines.single.map((line) => (line.quantity, line.price)), [
      (3, 1300),
      (1, 1500),
    ]);
    expect(cart.subTotal, 5400);

    // Loose tablets of the same product take from what is left.
    cart.addProduct(product, unit: units.first);
    expect(cart.maxQuantity(cart.items.last), 84);
    cart.setQuantity(1, 0);

    final order = await checkout();
    final lines = await OrderRepository().findProductsByOrderId(order);
    expect(lines.map((line) => line.price), [1300, 1500]);
    await products.loadProducts();
    expect(products.sellableStock(products.products.single), 84);
    expect(
      products.unitsToSell(products.products.single).last.sellingPrice,
      1500,
    );
  });

  test('expired pieces are in the stock, but cannot be sold', () async {
    final id = await addBiogesic(expiredDate: '2020-01-01');
    await StockRepository().setBatchStock(true);
    await buyStrips(id, 2);
    await products.loadProducts();

    final product = products.products.single;
    expect(products.availableStock(product), 44);
    expect(products.sellableStock(product), 20);
    cart.addProduct(product, unit: products.unitsToSell(product).last);
    expect(cart.subTotal, 1500);
    expect(cart.maxQuantity(cart.items.single), 2);
  });

  test('a changed price stops the checkout', () async {
    final id = await addBiogesic();
    await StockRepository().setBatchStock(true);
    await products.loadProducts();
    final product = products.products.single;
    cart.addProduct(product, unit: products.unitsToSell(product).last);

    final db = await DBProvider.instance.database;
    await db.update('product_batch_units', {'selling_price': 1400});
    await expectLater(checkout(), throwsA(isA<StockChangedException>()));
    expect(await db.query('orders'), isEmpty);

    await products.loadProducts();
    expect(cart.subTotal, 1400);
    await checkout();
    expect(
      (await db.query('products', where: 'id = $id')).single['stock_quantity'],
      14,
    );
  });

  test('without batches a line keeps the price it was added with', () async {
    await addBiogesic();
    await products.loadProducts();
    final product = products.products.single;
    cart.addProduct(product, unit: products.unitsToSell(product).last);
    expect(products.usesBatches, isFalse);
    expect(cart.saleLines, [cart.items]);
    expect(cart.maxQuantity(cart.items.single), 2);
    expect(products.sellableStock(product), 24);
  });

  test('a new product gets its unit prices in the first batch', () async {
    await StockRepository().setBatchStock(true);
    await addBiogesic();
    await products.loadProducts();
    final product = products.products.single;
    final batch = products.batchesOf(product.id!).single;
    expect(batch.quantityLeft, 24);
    expect(batch.unitPrices, {'Strip': 1300});
    expect(batch.expiredDate, '2099-03-31');
  });
}
