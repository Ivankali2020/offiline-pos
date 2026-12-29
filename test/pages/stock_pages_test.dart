import 'package:abpos/controllers/attribute_controller.dart';
import 'package:abpos/controllers/brand_controller.dart';
import 'package:abpos/controllers/category_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/controllers/unit_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/product_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/data/repositories/variant_repository.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/routes/app_pages.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/form/custom_dropdown_field.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

void main() {
  late Database db;

  tearDown(Get.reset);

  /// Lets the database answer, which the fake time of a test does not.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// A shop with batch stock and 24 tablets, on a small phone in [locale].
  Future<ProductController> openShop(
    WidgetTester tester, {
    Locale locale = LanguageService.english,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      db = await openShopTestDatabase();
      await db.insert('brands', {'name': 'No brand', 'seller_id': 1});
      await db.insert('categories', {'name': 'Painkillers', 'seller_id': 1});
      final id = await addBiogesic();
      await db.update('products', {
        'sku': '123',
        'brand_id': 1,
        'category_id': 1,
      });
      await StockRepository().setBatchStock(true);
      await buyStrips(id, 10);
      await StockRepository().addBatch(
        (productId: id, variantId: null),
        quantity: 5,
        expiredDate: '2020-01-31',
        batchNumber: 'A1',
      );
    });
    addTearDown(() => tester.runAsync(DBProvider.instance.close));

    final products = Get.put(ProductController());
    Get.put(AttributeController());
    Get.put(BrandController());
    Get.put(CategoryController());
    Get.put(SupplierController());
    Get.put(UnitController());
    Get.put(PurchaseController());
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light(),
        translations: AppTranslations(),
        locale: locale,
        getPages: AppPages.routes,
        home: const SizedBox(),
      ),
    );
    await settle(tester);
    return products;
  }

  Future<void> tapOn(WidgetTester tester, String text) async {
    final finder = find.text(text);
    // Lists only build what is near.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200);
    }
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder field(String label) => find.byWidgetPredicate(
    (widget) => widget is CustomTextField && widget.label == label,
  );

  Future<List<(int, String?)>> batches(WidgetTester tester) async => [
    for (final batch in (await tester.runAsync(
      () => StockRepository.findBatchesIn(db),
    ))!)
      (batch.quantityLeft, batch.expiredDate),
  ];

  testWidgets('saving a product keeps its stock and batches', (tester) async {
    final products = await openShop(tester);
    Get.toNamed(AppRoutes.productForm, arguments: products.products.single);
    await settle(tester);

    expect(field('Stock (Tablet)'), findsNothing);
    expect(field('Expired Date'), findsNothing);
    expect(find.text('Stock (Tablet)'), findsOneWidget);
    expect(find.text('129'), findsOneWidget);

    await tester.enterText(field('Product Name'), 'Biogesic 500');
    await tapOn(tester, 'Save');

    final product = products.products.single;
    expect(product.name, 'Biogesic 500');
    expect((product.stockQuantity, product.expiredDate), (129, '2020-01-31'));
    expect(await batches(tester), [
      (5, '2020-01-31'),
      (24, '2099-03-31'),
      (100, '2099-12-31'),
    ]);
  });

  testWidgets('only another base unit lets the stock be typed in', (
    tester,
  ) async {
    final products = await openShop(tester);
    // No purchase uses its units, so the base unit can change.
    await tester.runAsync(() async {
      final id = await addBiogesic(stock: 7);
      await db.update(
        'products',
        {'sku': '456', 'brand_id': 1, 'category_id': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
      await products.loadProducts();
    });
    Get.toNamed(AppRoutes.productForm, arguments: products.products.last);
    await settle(tester);

    Future<void> chooseBaseUnit(String name) async {
      final selector = find
          .ancestor(of: field('base_unit'.tr), matching: find.byType(InkWell))
          .first;
      await tester.ensureVisible(selector);
      await tester.pump();
      await tester.tap(selector);
      await settle(tester);
      await tapOn(tester, name);
    }

    await chooseBaseUnit('Box');
    expect(field('Expired Date'), findsOneWidget);
    await tester.enterText(field('Stock (Box)'), '50');

    await chooseBaseUnit('Tablet');
    expect(field('Stock (Tablet)'), findsNothing);
    await tapOn(tester, 'Save');
    expect(products.products.last.stockQuantity, 7);
    expect(await batches(tester), contains((7, '2099-03-31')));
  });

  testWidgets('the batches are listed as they are sold', (tester) async {
    final products = await openShop(tester);
    Get.toNamed(AppRoutes.productDetail, arguments: products.products.single);
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Add batch'), 200);

    final tops = [
      for (final left in [
        '5 Tablet left',
        '2 Strip, 4 Tablet left',
        '10 Strip left',
      ])
        tester.getTopLeft(find.text(left)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Expired'), findsOneWidget);

    await tapOn(tester, 'Remove expired');
    await tapOn(tester, 'Remove');
    expect(await batches(tester), [(24, '2099-03-31'), (100, '2099-12-31')]);
    expect(find.text('5 Tablet left'), findsNothing);
  });

  testWidgets('a batch can be corrected', (tester) async {
    final products = await openShop(tester);
    Get.toNamed(AppRoutes.productDetail, arguments: products.products.single);
    await settle(tester);
    await tapOn(tester, '5 Tablet left');

    await tester.enterText(field('Stock (Tablet)'), '3');
    await tapOn(tester, 'Save');
    expect((await batches(tester)).first, (3, '2020-01-31'));
    expect(products.products.single.stockQuantity, 127);
  });

  testWidgets('a batch is added to the chosen variant', (tester) async {
    final products = await openShop(tester);
    await tester.runAsync(() async {
      final id = await ProductRepository().insert(
        Product(
          sellerId: 1,
          name: 'Face cream',
          stockQuantity: 0,
          stockThreshold: 0,
          buyPrice: 0,
          sellPrice: 0,
          hasVariant: true,
          isActive: true,
        ),
      );
      await VariantRepository().syncForProduct(id, [
        for (final (name, stock) in [('100 ml', 5), ('50 ml', 0)])
          Variant(
            productId: id,
            name: name,
            stockQuantity: stock,
            sellPrice: 5000,
            buyPrice: 3000,
          ),
      ]);
      await products.loadProducts();
    });
    final product = products.products.last;
    Get.toNamed(AppRoutes.productDetail, arguments: product);
    await settle(tester);
    expect(find.text('100 ml · 5 left'), findsOneWidget);

    await tapOn(tester, 'Add batch');
    await tester.enterText(field('Quantity'), '8');
    await tapOn(tester, 'Add');
    expect(find.text('Required'), findsOneWidget);

    await tester.tap(find.byType(CustomDropdownField<int>));
    await settle(tester);
    await tester.tap(find.text('50 ml').last);
    await settle(tester);
    await tapOn(tester, 'Add');
    expect(find.text('50 ml · 8 left'), findsOneWidget);
    expect(products.availableStock(products.products.last), 13);
  });

  testWidgets('stock that came in is green, what went out is red', (
    tester,
  ) async {
    final products = await openShop(tester);
    final product = products.products.single;
    await tester.runAsync(() => sell([cartLine(product.id!)]));

    Get.toNamed(AppRoutes.stockMovement, arguments: product);
    await settle(tester);
    Color? colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf('+10 Strip'), AppColors.success);
    expect(colorOf('-1 Strip'), AppColors.danger);
  });

  // Text is much wider in tests than on a phone, so what fits here fits there.
  testWidgets('the pages fit on a small phone in Burmese', (tester) async {
    final products = await openShop(tester, locale: LanguageService.burmese);
    final product = products.products.single;

    Get.toNamed(AppRoutes.stockMovement, arguments: product);
    await settle(tester);
    expect(find.text('+10 Strip'), findsOneWidget);
    expect(find.textContaining('PUR-'), findsOneWidget);
    Get.back<void>();
    await settle(tester);

    Get.toNamed(AppRoutes.productDetail, arguments: product);
    await settle(tester);
    await tapOn(tester, 'add_batch'.tr);
    expect(find.text('expired_date'.tr), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
