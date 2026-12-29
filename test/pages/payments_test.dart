import 'package:abpos/controllers/expense_category_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/pages/expense/expense_form.dart';
import 'package:abpos/pages/manage/payment_form.dart';
import 'package:abpos/pages/manage/payment_page.dart';
import 'package:abpos/pages/order_return/order_return_form_page.dart';
import 'package:abpos/pages/purchase/purchase_create_page.dart';
import 'package:abpos/pages/purchase/purchase_detail_page.dart';
import 'package:abpos/pages/purchase/purchase_line_form.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/form/payment_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

/// Opens the shop with the controllers that all these pages need.
Future<Database> _openShop(WidgetTester tester) async {
  final db = await tester.runAsync(() async {
    final db = await openShopTestDatabase();
    await Get.put(PaymentController()).loadData();
    await Get.put(SettingsController()).loadSettings();
    return db;
  });
  addTearDown(() => tester.runAsync(db!.close));
  return db!;
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  Locale locale = LanguageService.english,
}) => tester.pumpWidget(
  GetMaterialApp(
    theme: AppTheme.light(),
    translations: AppTranslations(),
    locale: locale,
    home: page,
  ),
);

/// A sheet without the page below it.
Widget _sheet(Widget form) =>
    Scaffold(body: SingleChildScrollView(child: form));

/// The database answers in real time, which a test does not wait for.
Future<void> _waitForDatabase(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

String _selectedPayment(WidgetTester tester) {
  final chips = tester.widgetList<ChoiceChip>(
    find.descendant(
      of: find.byType(PaymentField),
      matching: find.byType(ChoiceChip),
    ),
  );
  return (chips.singleWhere((chip) => chip.selected).label as Text).data!;
}

void main() {
  tearDown(Get.reset);

  testWidgets('cash is locked, other methods can be changed', (tester) async {
    await _openShop(tester);
    await _pump(tester, const PaymentPage());

    Finder on(String name, Finder finder) => find.descendant(
      of: find.ancestor(of: find.text(name), matching: find.byType(InkWell)),
      matching: finder,
    );
    expect(on('Cash', find.byIcon(LucideIcons.lock)), findsOneWidget);
    expect(on('Cash', find.byType(AppMenuButton)), findsNothing);
    expect(on('KBZPay', find.byType(AppMenuButton)), findsOneWidget);
    expect(find.text('add_account'.tr), findsOneWidget);

    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentForm), findsNothing);
  });

  testWidgets('no other method can be called cash', (tester) async {
    await _openShop(tester);
    await _pump(tester, _sheet(const PaymentForm()));

    for (final name in ['Cash', ' cASH ', 'ငွေသား']) {
      await tester.enterText(_field('${'name'.tr} *'), name);
      await tester.tap(find.text('save'.tr));
      await tester.pump();
      expect(find.text('name_taken'.tr), findsOneWidget, reason: name);
    }
    await tester.enterText(_field('${'name'.tr} *'), 'Cash card');
    await tester.pump();
    expect(find.text('name_taken'.tr), findsNothing);
  });

  testWidgets('an expense shows cash in the language of the app', (
    tester,
  ) async {
    await _openShop(tester);
    await tester.runAsync(
      () => Get.put(ExpenseCategoryController()).loadCategories(),
    );
    final expense = Expense(
      id: 1,
      categoryId: 1,
      amount: 500,
      paymentMethod: 'cash',
    );
    await _pump(
      tester,
      _sheet(ExpenseForm(expense: expense)),
      locale: LanguageService.burmese,
    );

    expect(expense.paymentLabel, 'ငွေသား');
    // What is stored stays the name.
    final field = find.widgetWithText(DropdownButton<String>, 'ငွေသား');
    expect(tester.widget<DropdownButton<String>>(field).value, 'Cash');
  });

  testWidgets('a purchase asks how it was paid when something is paid', (
    tester,
  ) async {
    await _openShop(tester);
    Get.put(PurchaseCartController());
    await tester.runAsync(() => Get.put(SupplierController()).loadSuppliers());
    await _pump(tester, const PurchaseCreatePage());
    expect(find.byType(PaymentField), findsNothing);

    await tester.enterText(_field('paid'.tr), '500');
    await tester.pump();
    expect(_selectedPayment(tester), 'Cash');

    await tester.enterText(_field('paid'.tr), '0');
    await tester.pump();
    expect(find.byType(PaymentField), findsNothing);
  });

  testWidgets('a later payment of a purchase keeps its method', (tester) async {
    await _openShop(tester);
    final purchase = await tester.runAsync(() async {
      await Get.put(PurchaseController()).loadPurchases();
      final id = await buyStrips(await addBiogesic(), 1);
      return PurchaseRepository().findById(id);
    });
    await _pump(tester, PurchaseDetailPage(purchase: purchase!));
    await _waitForDatabase(tester);

    await tester.tap(find.text('record_payment'.tr));
    await tester.pumpAndSettle();
    expect(_selectedPayment(tester), 'Cash');
    await tester.tap(find.text('KBZPay'));
    await tester.pump();
    await tester.tap(find.text('save'.tr));
    await _waitForDatabase(tester);

    // The sheet is closed, so this is the payment history.
    expect(find.byType(PaymentField), findsNothing);
    expect(find.text('KBZPay'), findsOneWidget);
  });

  testWidgets('a refund starts with the method of the sale', (tester) async {
    final db = await _openShop(tester);
    final order = await tester.runAsync(() async {
      final id = await sell([cartLine(await addBiogesic())], paymentId: kbzPay);
      // Hidden after the sale, but still a choice for its refund.
      await db.update('payments', {'is_published': 0}, where: 'id = $kbzPay');
      await Get.find<PaymentController>().loadData();
      return Get.put(OrderController()).findOrder(id);
    });
    await _pump(tester, const Scaffold());
    Get.to(() => const OrderReturnFormPage(), arguments: order);
    await _waitForDatabase(tester);
    expect(_selectedPayment(tester), 'KBZPay');

    await tester.tap(find.text('Cash'));
    await tester.tap(find.text('return_all'.tr));
    await tester.pump();
    await tester.tap(find.text('confirm_return'.tr));
    await _waitForDatabase(tester);
    // The message that it was saved closes by itself.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final returns = await tester.runAsync(() => db.query('order_returns'));
    expect(returns!.single['payment_id'], cash);
  });

  testWidgets('a purchase line asks for the batch only with batch stock', (
    tester,
  ) async {
    final db = await _openShop(tester);
    const PurchaseLine line = (
      unit: null,
      quantity: 1,
      costPrice: 100,
      sellPrice: 150,
      expiredDate: '2020-01-31',
      batchNumber: null,
    );
    PurchaseLine? result;
    Future<void> open() async {
      await _pump(tester, const Scaffold());
      PurchaseLineForm.show(
        Get.context!,
        title: 'Tea',
        line: line,
        units: const [],
      ).then((value) => result = value);
      await tester.pumpAndSettle();
    }

    await open();
    expect(_field('batch_number'.tr), findsNothing);
    await tester.tap(find.text('save'.tr));
    await tester.pumpAndSettle();
    expect(result, line);

    await tester.runAsync(() async {
      await db.update('settings', {'batch_stock_enabled': 1});
      await Get.find<SettingsController>().loadSettings();
    });
    await open();
    expect(find.text('2020-01-31'), findsOneWidget);
    await tester.enterText(_field('batch_number'.tr), ' A12 ');
    await tester.pump();
    // The button never replaces a number that was typed in.
    expect(find.byIcon(LucideIcons.wandSparkles), findsNothing);
    await tester.tap(find.byIcon(LucideIcons.x).first);
    await tester.tap(find.text('save'.tr));
    await tester.pumpAndSettle();
    expect(result?.batchNumber, 'A12');
    expect(result?.expiredDate, isNull);

    Get.put(PurchaseCartController());
    await open();
    await tester.tap(find.byIcon(LucideIcons.wandSparkles));
    await _waitForDatabase(tester);
    expect(find.text('BTH-00001'), findsOneWidget);
    await tester.tap(find.text('save'.tr));
    await tester.pumpAndSettle();
    expect(result?.batchNumber, 'BTH-00001');
  });
}
