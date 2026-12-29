import 'package:abpos/controllers/cart_controller.dart';
import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/pages/cart/checkout_page.dart';
import 'package:abpos/pages/cart/sell_page.dart';
import 'package:abpos/pages/cash_register/register_gate.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../shop_test_database.dart';

/// The database answers in real time, which a test does not wait for.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// A shop with 24 old and 100 new tablets, on a small phone.
Future<void> _pumpSellPage(
  WidgetTester tester, {
  required bool usesRegister,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.runAsync(() async {
    await openShopTestDatabase();
    final id = await addBiogesic();
    await StockRepository().setBatchStock(true);
    await buyStrips(id, 10);
    if (usesRegister) await CashRegisterRepository().setEnabled(true);
    await Get.put(SettingsController()).loadSettings();
    await Get.put(ProductController()).loadProducts();
    await Get.put(PaymentController()).loadData();
    await Get.put(CashRegisterController()).load();
    Get.put(CartController());
    Get.put(OrderController());
  });
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: LanguageService.english,
      theme: AppTheme.light(),
      home: const SellPage(),
      getPages: [
        GetPage(name: AppRoutes.checkout, page: () => const CheckoutPage()),
      ],
    ),
  );
  await _settle(tester);
}

void main() {
  tearDown(() async {
    Get.reset();
    await DBProvider.instance.close();
  });

  testWidgets('selling needs an open register', (tester) async {
    await _pumpSellPage(tester, usesRegister: true);
    expect(find.byType(RegisterClosedView), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);

    await tester.tap(find.text('register_open'.tr));
    await _settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '10000');
    await tester.tap(find.text('register_open_button'.tr));
    await _settle(tester);
    expect(find.byType(RegisterClosedView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.textContaining('Open since'), findsNothing);
  });

  testWidgets('the cart shows both prices of a split line', (tester) async {
    await _pumpSellPage(tester, usesRegister: false);
    expect(find.byType(RegisterClosedView), findsNothing);

    await tester.tap(find.byType(ProductCard));
    await _settle(tester);
    expect(find.text('1,300 Ks'), findsOneWidget);
    await tester.tap(find.text('Strip'));
    await _settle(tester);
    Get.find<CartController>().setQuantity(0, 4);
    await _settle(tester);

    await tester.tap(find.text('5,400 Ks'));
    await _settle(tester);
    expect(find.text('3 Strip × 1,300 Ks'), findsOneWidget);
    expect(find.text('1 Strip × 1,500 Ks'), findsOneWidget);
    await tester.tap(find.text('checkout'.tr).last);
    await _settle(tester);
    expect(find.byType(CheckoutPage), findsOneWidget);
    expect(Get.find<CartController>().selectedPaymentId.value, cash);
  });
}
