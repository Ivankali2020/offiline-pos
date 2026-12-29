import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/expense_repository.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/pages/cash_register/cash_register_page.dart';
import 'package:abpos/pages/cash_register/register_gate.dart';
import 'package:abpos/pages/cash_register/register_report.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../shop_test_database.dart';

/// The day of `cash_register_plan.md`: 68,700 should be in the drawer.
Future<void> _addDay() async {
  final now = DateTime.now().toIso8601String();
  final product = await addBiogesic(stock: 1000);
  Future<int> sale(double price, {int paymentId = cash}) =>
      sell([cartLine(product, price: price)], paymentId: paymentId);

  await CashRegisterRepository().open(amount: 10000, name: 'Su');
  final refunded = await sale(1300);
  await sale(83700);
  await sale(40000, paymentId: kbzPay);
  final db = await DBProvider.instance.database;
  await db.insert('expanse_categories', {'name': 'Transport'});
  await ExpenseRepository().insert(
    Expense(
      categoryId: 1,
      amount: 5000,
      paymentMethod: 'Cash',
      transactionType: 'expense',
      createdAt: now,
    ),
  );
  final line = (await OrderRepository().findProductsByOrderId(refunded)).single;
  await OrderReturnRepository().createOrderReturn(
    OrderReturn(invoiceNumber: 'RET-1', orderId: refunded, sellerId: 1),
    [
      OrderReturnProduct(
        orderReturnId: 0,
        orderProductId: line.id!,
        quantity: 1,
        isRestocked: true,
      ),
    ],
  );
  await PurchaseRepository().savePurchaseWithProducts(
    Purchase(
      invoiceNumber: 'PUR-1',
      sellerId: 1,
      totalAmount: 20000,
      paidAmount: 20000,
      dueAmount: 0,
      status: 'pending',
      paymentId: cash,
      createdAt: now,
    ),
    const [],
  );
}

/// Lets the database answer, which it does outside the time of the test, and
/// then the page.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// Shows [page] on a small phone.
Future<void> _pumpPage(
  WidgetTester tester, {
  Widget page = const CashRegisterPage(),
  Locale locale = LanguageService.english,
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Get
    ..put(SettingsController())
    ..put(OrderController())
    ..put(PurchaseController())
    ..put(PaymentController())
    ..put(CashRegisterController());
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light(),
      translations: AppTranslations(),
      locale: locale,
      home: page,
    ),
  );
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label).last;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await _settle(tester);
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

/// The amount in the row of [label].
Finder _amount(String label, String amount) => find.descendant(
  of: find.widgetWithText(Row, label),
  matching: find.text(amount),
);

void main() {
  setUp(() async {
    await openShopTestDatabase();
    await CashRegisterRepository().setEnabled(true);
  });
  tearDown(() async {
    Get.reset();
    await DBProvider.instance.close();
  });

  testWidgets('count, see the result, count again and close', (tester) async {
    await tester.runAsync(_addDay);
    await _pumpPage(tester);
    await tester.scrollUntilVisible(
      find.text('+40,000 Ks'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('KBZPay'), findsOneWidget);
    expect(find.textContaining('68,700'), findsNothing);

    await _tap(tester, 'Close register');
    expect(find.textContaining('68,700'), findsNothing);
    await tester.enterText(_field('Count the drawer *'), '9000');
    await _tap(tester, 'Next');
    expect(_amount('Short', '-59,700 Ks'), findsOneWidget);
    // Not more than what was counted.
    expect(find.widgetWithText(TextFormField, '9000'), findsOneWidget);

    await _tap(tester, 'Count again');
    expect(find.textContaining('68,700'), findsNothing);
    await tester.enterText(_field('Count the drawer *'), '68500');
    await _tap(tester, 'Next');
    for (final (label, amount) in [
      ('Opening cash', '10,000 Ks'),
      ('Cash sales', '+85,000 Ks'),
      ('Cash expenses', '-5,000 Ks'),
      ('Cash refunds', '-1,300 Ks'),
      ('Paid to suppliers', '-20,000 Ks'),
      ('Should be', '68,700 Ks'),
      ('Counted', '68,500 Ks'),
      ('Short', '-200 Ks'),
      ('KBZPay', '40,000 Ks'),
    ]) {
      expect(_amount(label, amount), findsOneWidget, reason: label);
    }
    expect(_amount('Cash in', '0 Ks'), findsNothing);

    await tester.enterText(_field('Stays in the drawer *'), '68501');
    await _tap(tester, 'Close');
    expect(find.text('This is more than you counted'), findsOneWidget);
    await tester.enterText(_field('Stays in the drawer *'), '10000');
    await _tap(tester, 'Close');

    expect(find.text('Short -200 Ks'), findsOneWidget);
    final register = Get.find<CashRegisterController>().closed.single;
    expect((register.expectedAmount, register.keptAmount), (68700, 10000));

    await _tap(tester, 'Short -200 Ks');
    expect(_amount('Should be', '68,700 Ks'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('+83,700 Ks'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  });

  testWidgets('open with the suggested amount, then take cash out', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final registers = CashRegisterRepository();
      await registers.open(amount: 0);
      await registers.close(
        (await registers.findOpen())!,
        counted: 7000,
        kept: 7000,
      );
    });
    await _pumpPage(tester);
    expect(find.text('Over +7,000 Ks'), findsOneWidget);

    await _tap(tester, 'Open register');
    expect(find.widgetWithText(TextFormField, '7000'), findsOneWidget);
    await _tap(tester, 'Open');
    expect(find.text('No money has moved yet'), findsOneWidget);

    await _tap(tester, 'Cash in / out');
    await _tap(tester, 'Cash out');
    await tester.enterText(_field('Amount *'), '500');
    await _tap(tester, 'Save');
    expect(find.text('-500 Ks'), findsOneWidget);
  });

  testWidgets('a sale and a purchase open from their movements', (
    tester,
  ) async {
    await tester.runAsync(_addDay);
    await _pumpPage(tester);
    await _tap(tester, 'PUR-1');
    expect(find.byType(PurchaseDetailPage), findsOneWidget);
    Get.back<void>();
    await _settle(tester);

    await _tap(tester, '+40,000 Ks');
    expect(find.byType(OrderDetailPage), findsOneWidget);
  });

  testWidgets('reminds of a register from an earlier day only', (tester) async {
    final registers = CashRegisterRepository();
    await tester.runAsync(
      () => registers.open(amount: 0, now: DateTime(2026, 3, 6, 8, 30)),
    );
    await _pumpPage(
      tester,
      page: const Scaffold(body: Column(children: [RegisterOpenSinceBar()])),
    );
    expect(find.text('Open since 06 Mar, 08:30 AM'), findsOneWidget);

    await _tap(tester, 'Close');
    await tester.enterText(_field('Count the drawer *'), '0');
    await _tap(tester, 'Next');
    await _tap(tester, 'Close');
    expect(find.textContaining('Open since'), findsNothing);

    await tester.runAsync(
      () => Get.find<CashRegisterController>().openRegister(amount: 0),
    );
    await _settle(tester);
    expect(find.textContaining('Open since'), findsNothing);
  });

  testWidgets('fits on a small phone in Burmese', (tester) async {
    await tester.runAsync(_addDay);
    await _pumpPage(tester, locale: LanguageService.burmese);
    await _tap(tester, 'register_close'.tr);
    await tester.enterText(find.byType(TextFormField), '68500');
    await _tap(tester, 'register_next'.tr);
    expect(_amount('register_expected'.tr, '68,700 Ks'), findsOneWidget);
  });

  test('a register is from an earlier day after midnight', () {
    const register = CashRegister(
      id: 1,
      openedAt: '2026-12-28T08:30:00.000',
      openingAmount: 0,
    );
    bool isEarlier(DateTime now) =>
        RegisterOpenSinceBar.isFromEarlierDay(register, now);

    expect(isEarlier(DateTime(2026, 12, 28, 23, 59)), isFalse);
    expect(isEarlier(DateTime(2026, 12, 29)), isTrue);
    expect(isEarlier(DateTime(2027, 1, 1)), isTrue);
  });

  test('a difference that is not shown is none', () {
    expect(RegisterResult.of(-0.4), RegisterResult.correct);
    expect(RegisterResult.of(-1), RegisterResult.short);
    expect(RegisterResult.of(1), RegisterResult.over);
  });
}
