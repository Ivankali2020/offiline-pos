import 'dart:math';

import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Which purchases to show. One is pending until its products are added to the
/// stock.
enum PurchaseFilter {
  all,
  pending,
  completed;

  String get label => name.tr;

  bool matches(Purchase purchase) => switch (this) {
    all => true,
    pending => !purchase.isCompleted,
    completed => purchase.isCompleted,
  };
}

class PurchaseController extends GetxController {
  final PurchaseRepository _repository = PurchaseRepository();
  final RxList<Purchase> purchases = <Purchase>[].obs;
  final RxString searchQuery = ''.obs;
  final Rx<PurchaseFilter> filter = PurchaseFilter.all.obs;

  @override
  void onInit() {
    super.onInit();
    loadPurchases();
  }

  Future<void> loadPurchases() async {
    purchases.assignAll(await _repository.findAll());
  }

  List<Purchase> get filteredPurchases {
    final query = searchQuery.value.trim().toLowerCase();
    bool matches(String? value) =>
        value?.toLowerCase().contains(query) ?? false;

    return purchases
        .where(
          (purchase) =>
              filter.value.matches(purchase) &&
              (query.isEmpty ||
                  matches(purchase.invoiceNumber) ||
                  matches(purchase.supplierName) ||
                  matches(purchase.note)),
        )
        .toList();
  }

  int count(PurchaseFilter filter) => purchases.where(filter.matches).length;

  Future<List<PurchaseProduct>> getPurchaseProducts(int purchaseId) =>
      _repository.findProductsByPurchaseId(purchaseId);

  /// Saves a pending purchase. Stock and prices change in [completePurchase].
  Future<Purchase> createPurchase(
    List<PurchaseProduct> products, {
    required double paidAmount,
    int? supplierId,
    String? note,
  }) async {
    final now = DateTime.now();
    final total = products.fold(0.0, (sum, item) => sum + item.totalCost);
    final id = await _repository.savePurchaseWithProducts(
      Purchase(
        invoiceNumber: 'PUR-${DateFormat('yyyyMMddHHmmss').format(now)}',
        sellerId: 1,
        supplierId: supplierId,
        totalAmount: total,
        paidAmount: paidAmount,
        dueAmount: max(0, total - paidAmount),
        status: 'pending',
        note: note,
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      ),
      products,
    );
    await loadPurchases();
    return (await _repository.findById(id))!;
  }

  /// Adds the products to the stock and updates their prices. Returns the
  /// purchase as it is now.
  Future<Purchase?> completePurchase(int purchaseId) async {
    await _repository.completePurchase(purchaseId);
    await loadPurchases();
    if (Get.isRegistered<ProductController>()) {
      await Get.find<ProductController>().loadProducts();
    }
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().loadMetrics();
    }
    return _repository.findById(purchaseId);
  }
}
