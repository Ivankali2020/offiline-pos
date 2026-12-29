import 'package:abpos/controllers/expense_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/sample/sample_data_service.dart';
import 'package:abpos/data/sample/sample_shops.dart';
import 'package:abpos/services/app_refresh_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class SampleDataController extends GetxController {
  SampleDataController({this.canReplace = kDebugMode});

  /// Whether existing data may be deleted for a sample shop. That must never
  /// happen in a real shop, so only test builds do it.
  final bool canReplace;

  final SampleDataService _service = SampleDataService();
  final RxBool isBusy = false.obs;

  /// Whether to offer the sample shops. [create] looks more closely.
  bool get isOffered =>
      canReplace ||
      Get.find<ProductController>().products.isEmpty &&
          Get.find<ExpenseController>().expenses.isEmpty;

  Future<bool> isShopEmpty() => _service.isShopEmpty();

  /// Throws a [ShopNotEmptyException] when the shop has data, except with
  /// [replaceAll] where [canReplace] allows it.
  Future<void> create(SampleShop shop, {bool replaceAll = false}) async {
    isBusy.value = true;
    try {
      if (replaceAll && canReplace) {
        await DBProvider.instance.resetDatabaseToDefaults();
      }
      try {
        await _service.create(shop);
      } finally {
        // Also shows what was saved before something failed.
        await AppRefreshService.refreshAll();
      }
    } finally {
      isBusy.value = false;
    }
  }
}
