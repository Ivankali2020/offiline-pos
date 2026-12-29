import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Has no database, so it never stops loading by itself.
class _FakeProductController extends ProductController {
  @override
  Future<void> loadProducts() async {}
}

Future<void> _pump(WidgetTester tester, Widget body) => tester.pumpWidget(
  GetMaterialApp(
    theme: AppTheme.light(),
    translations: AppTranslations(),
    locale: LanguageService.english,
    home: Scaffold(body: body),
  ),
);

void main() {
  tearDown(Get.reset);

  testWidgets('a list shows grey cards until its items are here', (
    tester,
  ) async {
    final isLoading = true.obs;
    final items = <String>[].obs;
    await _pump(
      tester,
      Obx(
        () => AppListView(
          items: items.toList(),
          isLoading: isLoading.value,
          empty: const Text('empty'),
          itemBuilder: Text.new,
        ),
      ),
    );
    expect(find.byType(SkeletonTile), findsWidgets);
    expect(find.text('empty'), findsNothing);

    items.add('Tea');
    isLoading.value = false;
    // Also ends the pulse, or this would never settle.
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonTile), findsNothing);
    expect(find.text('Tea'), findsOneWidget);

    items.clear();
    await tester.pumpAndSettle();
    expect(find.text('empty'), findsOneWidget);
  });

  testWidgets('does not move when animations are turned off', (tester) async {
    await _pump(
      tester,
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: AppLoading(skeleton: SkeletonRows(count: 2), child: null),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonRow), findsNWidgets(2));
  });

  testWidgets('products are not called missing while they load', (
    tester,
  ) async {
    final controller = Get.put<ProductController>(_FakeProductController());
    await _pump(
      tester,
      ProductGrid(
        products: const [],
        itemBuilder: (product) => Text(product.name),
      ),
    );
    expect(find.text('no_products'.tr), findsNothing);

    // An empty shop does not change the list, only the flag.
    controller.isLoading.value = false;
    await tester.pumpAndSettle();
    expect(find.text('no_products'.tr), findsOneWidget);
  });

  testWidgets('a date list has one line per day', (tester) async {
    await _pump(
      tester,
      AppDateList(
        items: const [
          '2026-03-06T10:00:00.000',
          '2026-03-06 09:00:00',
          '2026-03-05 09:00:00',
          'unknown',
        ],
        dateOf: (item) => item,
        describe: (items) => ['${items.length} rows'],
        empty: const SizedBox.shrink(),
        itemBuilder: (item) => const SizedBox(height: 10),
      ),
    );
    expect(find.text('06 Mar 2026'), findsOneWidget);
    expect(find.text('2 rows'), findsOneWidget);
    expect(find.text('05 Mar 2026'), findsOneWidget);
    expect(find.text('unknown_date'.tr), findsOneWidget);
    expect(find.text('1 rows'), findsNWidgets(2));
  });
}
