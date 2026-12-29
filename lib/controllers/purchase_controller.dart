import 'dart:math';

import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Which purchases to show. One is pending until its products are added to the
/// stock, and unpaid while money is due.
enum PurchaseFilter {
  all,
  pending,
  unpaid,
  completed;

  String get label => name.tr;

  bool matches(Purchase purchase) => switch (this) {
    all => true,
    pending => !purchase.isCompleted,
    unpaid => purchase.dueAmount > 0,
    completed => purchase.isCompleted,
  };
}

class PurchaseController extends GetxController {
  final PurchaseRepository _repository = PurchaseRepository();
  final RxList<Purchase> purchases = <Purchase>[].obs;
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;
  final Rx<PurchaseFilter> filter = PurchaseFilter.all.obs;

  /// Only the purchases from this supplier, or null for all.
  final Rxn<int> supplierId = Rxn<int>();

  @override
  void onInit() {
    super.onInit();
    loadPurchases();
  }

  Future<void> loadPurchases() async {
    try {
      purchases.assignAll(await _repository.findAll());
    } finally {
      isLoading.value = false;
    }
  }

  List<Purchase> get filteredPurchases {
    final query = searchQuery.value.trim().toLowerCase();
    bool matches(String? value) =>
        value?.toLowerCase().contains(query) ?? false;

    return _fromSupplier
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

  int count(PurchaseFilter filter) =>
      _fromSupplier.where(filter.matches).length;

  Iterable<Purchase> get _fromSupplier {
    final id = supplierId.value;
    return id == null ? purchases : _purchasesOf(id);
  }

  Iterable<Purchase> _purchasesOf(int? supplierId) =>
      purchases.where((purchase) => purchase.supplierId == supplierId);

  /// What was bought from a supplier, and what is still to pay.
  ({int count, double amount, double due}) totalsOf(int? supplierId) {
    var count = 0;
    var amount = 0.0;
    var due = 0.0;
    for (final purchase in _purchasesOf(supplierId)) {
      count++;
      amount += purchase.totalAmount;
      due += purchase.dueAmount;
    }
    return (count: count, amount: amount, due: due);
  }

  Future<List<PurchaseProduct>> getPurchaseProducts(int purchaseId) =>
      _repository.findProductsByPurchaseId(purchaseId);

  Future<List<PurchasePayment>> getPayments(int purchaseId) =>
      _repository.findPayments(purchaseId);

  /// Returns the purchase with its new paid and due amounts.
  Future<Purchase?> addPayment(PurchasePayment payment) async {
    await _repository.addPayment(payment);
    await loadPurchases();
    return _repository.findById(payment.purchaseId);
  }

  /// Returns the purchase with its new paid and due amounts.
  Future<Purchase?> deletePayment(PurchasePayment payment) async {
    await _repository.deletePayment(payment);
    await loadPurchases();
    return _repository.findById(payment.purchaseId);
  }

  /// The unit a product was bought in the last time, or null.
  Future<int?> findLastUnitId(int productId) =>
      _repository.findLastUnitId(productId);

  /// [paymentId] is how the [paidAmount] was paid.
  ///
  /// Saves a pending purchase. Stock and prices change in [completePurchase].
  Future<Purchase> createPurchase(
    List<PurchaseProduct> products, {
    required double paidAmount,
    int? paymentId,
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
        paymentId: paidAmount > 0 ? paymentId : null,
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
