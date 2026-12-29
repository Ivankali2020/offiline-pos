import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/printer_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/receipt_paper.dart';
import 'package:abpos/models/settings.dart';
import 'package:abpos/pages/cash_register/cash_register_guide_page.dart';
import 'package:abpos/pages/product/batch_guide_page.dart';
import 'package:abpos/pages/settings/settings_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../shop_test_database.dart';

/// Has no database. [problem] is thrown when a feature is changed.
class _FakeSettingsController extends SettingsController {
  _FakeSettingsController({this.isOn = false, this.problem});

  bool isOn;
  Object? problem;

  @override
  Future<void> loadSettings() async => settings.value = Settings(
    storeName: 'Shop',
    currencyCode: 'MMK',
    currencySymbol: 'Ks',
    taxRate: 0,
    paper: ReceiptPaper.mm80,
    batchStockEnabled: isOn,
    cashRegisterEnabled: isOn,
  );

  @override
  Future<void> setBatchStock(bool isOn) => _change(isOn);

  @override
  Future<void> setCashRegister(bool isOn) => _change(isOn);

  Future<void> _change(bool isOn) async {
    // Long enough to see that the page is covered.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (problem case final problem?) throw problem;
    this.isOn = isOn;
    await loadSettings();
  }
}

class _FakePrinterController extends PrinterController {
  @override
  Future<void> loadPrinters() async {}
}

/// Has an open register.
class _FakeCashRegisterController extends CashRegisterController {
  @override
  Future<void> load() async =>
      open.value = const CashRegister(id: 1, openedAt: '', openingAmount: 0);
}

/// Opens [page] on a phone of 360 dp. It is so high that all of a page is built.
Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  Locale locale = LanguageService.english,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 4000);
  addTearDown(tester.view.reset);
  Get.put<PrinterController>(_FakePrinterController());

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light(),
      translations: AppTranslations(),
      locale: locale,
      home: page,
      getPages: [
        GetPage(
          name: AppRoutes.cashRegisterGuide,
          page: () => const CashRegisterGuidePage(),
        ),
        GetPage(name: AppRoutes.batchGuide, page: () => const BatchGuidePage()),
        GetPage(
          name: AppRoutes.cashRegister,
          page: () => const Text('register page'),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps the button of the guide and waits until the feature is changed.
Future<void> _tapAndWait(WidgetTester tester, Finder button) async {
  await tester.tap(button);
  await tester.pump();
  expect(find.byType(CircularProgressIndicator), findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// A snackbar closes by itself after some seconds.
Future<void> _waitForSnackbar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  for (final MapEntry(key: locale, value: language)
      in LanguageService.names.entries) {
    for (final (page, chips) in [
      (const CashRegisterGuidePage(), 3),
      (const BatchGuidePage(), 6),
      (const SettingsPage(), 0),
    ]) {
      testWidgets('${page.runtimeType} fits a small phone in $language', (
        tester,
      ) async {
        Get.put<SettingsController>(_FakeSettingsController());
        await _pump(tester, page, locale: locale);
        expect(find.byType(ChoiceChip), findsNWidgets(chips));

        for (var index = 0; index < chips; index++) {
          await tester.tap(find.byType(ChoiceChip).at(index));
          await tester.pumpAndSettle();
          final chip = tester.widget<ChoiceChip>(
            find.byType(ChoiceChip).at(index),
          );
          expect(chip.selected, isTrue);
        }
        // Texts without a translation show their key.
        expect(find.textContaining('_guide_'), findsNothing);
        expect(find.textContaining('feature_'), findsNothing);
      });
    }
  }

  testWidgets('the examples show the amounts of the plans', (tester) async {
    Get.put<SettingsController>(_FakeSettingsController());
    await _pump(tester, const CashRegisterGuidePage());
    expect(find.text('90,000 Ks'), findsNWidgets(2));
    expect(find.text('0 Ks'), findsOneWidget);

    await tester.tap(find.text('Money missing'));
    await tester.pumpAndSettle();
    expect(find.text('-500 Ks'), findsOneWidget);
    expect(find.text('register_guide_missing_tip'.tr), findsOneWidget);

    await tester.tap(find.text('With KBZPay'));
    await tester.pumpAndSettle();
    expect(find.text('60,000 Ks'), findsNWidgets(2));
    expect(find.text('KBZPay 40,000 Ks is not in the drawer.'), findsOneWidget);

    await _pump(tester, const BatchGuidePage());
    for (final (shop, total) in [
      ('Pharmacy', '5,400 Ks'),
      ('Grocery', '12,400 Ks'),
      ('Cosmetics', '2,550 Ks'),
    ]) {
      await tester.tap(find.text(shop));
      await tester.pumpAndSettle();
      expect(find.text(total), findsOneWidget);
    }
    await tester.tap(find.text('Clothes'));
    await tester.pumpAndSettle();
    expect(find.text('batch_guide_no_expiry'.tr), findsOneWidget);
  });

  testWidgets('a feature is turned on and off from its guide', (tester) async {
    Get.put<SettingsController>(_FakeSettingsController());
    await _pump(tester, const SettingsPage());
    expect(find.text('Off'), findsNWidgets(2));

    await tester.tap(find.text('Batch stock'));
    await tester.pumpAndSettle();
    await _tapAndWait(tester, find.text('Turn on'));
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Batch stock is on.'), findsOneWidget);
    expect(find.text('On'), findsWidgets);
    await _waitForSnackbar(tester);

    await tester.tap(find.text('Batch stock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(find.text('batch_guide_turn_off_text'.tr), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(BatchGuidePage), findsOneWidget);

    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    await _tapAndWait(tester, find.text('Turn off').last);
    expect(find.text('Batch stock is off.'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(2));
    await _waitForSnackbar(tester);
  });

  testWidgets('an open register must be closed first', (tester) async {
    Get.put<SettingsController>(_FakeSettingsController(isOn: true));
    Get.put<CashRegisterController>(_FakeCashRegisterController());
    await _pump(tester, const CashRegisterGuidePage());
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(find.text('register_guide_still_open'.tr), findsOneWidget);
    expect(find.text('register_guide_turn_off_text'.tr), findsNothing);

    await tester.tap(find.text('Go to register'));
    await tester.pumpAndSettle();
    expect(find.text('register page'), findsOneWidget);
  });

  testWidgets('a guide stays open when the change fails', (tester) async {
    Get.put<SettingsController>(
      _FakeSettingsController(problem: StateError('locked')),
    );
    await _pump(tester, const BatchGuidePage());
    await _tapAndWait(tester, find.text('Turn on'));
    expect(find.text('save_failed'.tr), findsOneWidget);
    expect(find.text('Turn on'), findsOneWidget);
    await _waitForSnackbar(tester);
  });

  testWidgets('the settings form and the features leave each other alone', (
    tester,
  ) async {
    final settings = SettingsController();
    await tester.runAsync(() async {
      await openShopTestDatabase();
      await settings.loadSettings();
    });
    Get.put(settings);
    await _pump(tester, const SettingsPage());

    final storeName = find.widgetWithText(TextFormField, 'Shop');
    await tester.enterText(storeName, 'New name');
    await tester.runAsync(() async {
      await settings.setBatchStock(true);
      await settings.setCashRegister(true);
    });
    await tester.pumpAndSettle();
    expect(find.text('On'), findsNWidgets(2));
    expect(find.widgetWithText(TextFormField, 'New name'), findsOneWidget);

    await tester.runAsync(() async {
      final isSaved = settings.settings.stream.first;
      await tester.tap(find.text('Save'));
      await isSaved;
    });
    await tester.pumpAndSettle();
    expect(settings.settings.value?.storeName, 'New name');
    expect(settings.usesBatches, isTrue);
    expect(settings.usesCashRegister, isTrue);
    expect(find.text('On'), findsNWidgets(2));
    await _waitForSnackbar(tester);
  });
}
