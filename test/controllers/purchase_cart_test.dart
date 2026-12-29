import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

void main() {
  late Database db;
  late PurchaseCartController cart;

  setUp(() async {
    db = await openShopTestDatabase();
    Get.put(ProductController());
    cart = Get.put(PurchaseCartController());
  });
  tearDown(() async {
    Get.reset();
    await DBProvider.instance.close();
  });

  test('a generated batch number is never used twice', () async {
    final id = await addBiogesic();
    await StockRepository().setBatchStock(true);
    expect(await cart.nextBatchNumber(), 'BTH-00001');

    // A batch that was added on the product page. Other texts do not count.
    for (final number in ['BTH-00004', 'BTH-77-A', 'BTH-', 'LOT-90', null]) {
      await StockRepository().addBatch(
        (productId: id, variantId: null),
        quantity: 1,
        batchNumber: number,
      );
    }
    expect(await cart.nextBatchNumber(), 'BTH-00005');

    // A purchase that is not in the stock yet.
    await buyStrips(id, 1);
    await db.update('purchase_products', {'batch_number': 'BTH-00008'});
    expect(await cart.nextBatchNumber(), 'BTH-00009');

    // A line of the purchase that is being typed in.
    final products = Get.find<ProductController>();
    await products.loadProducts();
    const PurchaseLine line = (
      unit: null,
      quantity: 1,
      costPrice: 100,
      sellPrice: 150,
      expiredDate: null,
      batchNumber: 'BTH-99999',
    );
    cart.setProduct(products.products.single, null, line);
    expect(await cart.nextBatchNumber(), 'BTH-100000');
  });
}
