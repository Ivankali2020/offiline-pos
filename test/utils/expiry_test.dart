import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/utils/expiry.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shop_test_database.dart';

/// The date text of the day in [days] days.
String inDays(int days) {
  final now = DateTime.now();
  return formatDateInput(DateTime(now.year, now.month, now.day + days));
}

void main() {
  test('a date is near for 30 days and expired after its day', () {
    final check = ExpiryCheck(DateTime(2026, 12, 29, 23, 59));
    (bool, bool) of(String? date) =>
        (check.isNear(date), check.isExpired(date));

    expect(of('2026-12-28'), (true, true));
    expect(of('2026-12-29'), (true, false));
    expect(of('2027-01-28'), (true, false));
    expect(of('2027-01-28 00:00:00'), (true, false));
    expect(of('2027-01-29'), (false, false));
    expect(of(null), (false, false));
  });

  group('the Expiring filter', () {
    setUp(openShopTestDatabase);
    tearDown(() => DBProvider.instance.close());

    Future<List<int?>> expiring() async {
      final controller = ProductController();
      await controller.loadProducts();
      controller.stockFilter.value = StockFilter.expiring;
      final ids = [
        for (final product in controller.filteredProducts) product.id,
      ];
      expect(controller.countStock(StockFilter.expiring), ids.length);
      return ids;
    }

    test('has what expires soon or is expired, only with stock', () async {
      final soon = await addBiogesic(expiredDate: inDays(30));
      final expired = await addBiogesic(expiredDate: inDays(-1));
      await addBiogesic(expiredDate: inDays(31));
      await addBiogesic(expiredDate: null);
      await addBiogesic(stock: 0, expiredDate: inDays(1));
      expect(await expiring(), [soon, expired]);
    });

    test('looks at the variants of a product that has them', () async {
      Future<int> addCream(Map<String, int> stockByDate) async {
        final id = await ProductRepository().insert(
          Product(
            sellerId: 1,
            name: 'Cream',
            stockQuantity: 0,
            stockThreshold: 0,
            buyPrice: 0,
            sellPrice: 0,
            hasVariant: true,
            isActive: true,
          ),
        );
        await VariantRepository().syncForProduct(id, [
          for (final MapEntry(key: date, value: stock) in stockByDate.entries)
            Variant(
              productId: id,
              name: date,
              stockQuantity: stock,
              sellPrice: 5000,
              buyPrice: 3000,
              expiredDate: date,
            ),
        ]);
        return id;
      }

      final near = await addCream({inDays(90): 5, inDays(3): 2});
      await addCream({inDays(90): 5, inDays(3): 0});
      expect(await expiring(), [near]);
    });
  });
}
