import 'dart:math';

import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/stock_repository.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/models/variant.dart';
import 'package:get/get.dart';

/// The products of a purchase that is not saved yet.
class PurchaseCartController extends GetxController {
  final RxList<PurchaseProduct> items = <PurchaseProduct>[].obs;

  double get totalAmount => items.fold(0, (sum, item) => sum + item.totalCost);

  int get totalQuantity =>
      items.fold(0, (sum, item) => sum + item.invoiceQuantity);

  /// How many of a product are picked, all its variants together.
  int quantityOfProduct(int? productId) => items
      .where((item) => item.productId == productId)
      .fold(0, (sum, item) => sum + item.invoiceQuantity);

  PurchaseProduct? find(Product product, [Variant? variant]) =>
      items.firstWhereOrNull(
        (item) => item.productId == product.id && item.variantId == variant?.id,
      );

  /// The units of the product of [item], smallest first.
  List<ProductUnit> unitsOf(PurchaseProduct item) =>
      _unitsOfProduct(item.productId);

  static List<ProductUnit> _unitsOfProduct(int productId) {
    final controller = Get.find<ProductController>();
    final product = controller.products.firstWhereOrNull(
      (product) => product.id == productId,
    );
    return product == null ? const [] : controller.unitsOf(product);
  }

  /// What was typed in for [item].
  PurchaseLine lineOf(PurchaseProduct item) => (
    unit: unitsOf(
      item,
    ).firstWhereOrNull((unit) => unit.unitId == item.purchaseUnitId),
    quantity: item.invoiceQuantity,
    costPrice: item.costPrice,
    sellPrice: item.sellPrice ?? 0,
    expiredDate: item.expiredDate,
    batchNumber: item.batchNumber,
  );

  /// Adds a product, or changes its line when it is already picked.
  void setProduct(Product product, Variant? variant, PurchaseLine line) {
    final picked = find(product, variant);
    if (picked != null) {
      updateLine(items.indexOf(picked), line);
      return;
    }

    items.add(
      _build(
        line,
        productId: product.id ?? 0,
        variantId: variant?.id,
        productName: product.name,
        variantName: variant?.name,
      ),
    );
  }

  void updateLine(int index, PurchaseLine line) {
    final item = items[index];
    items[index] = _build(
      line,
      productId: item.productId,
      variantId: item.variantId,
      productName: item.productName,
      variantName: item.variantName,
    );
  }

  /// Removes the line when nothing is left.
  void updateQuantity(int index, int delta) {
    final item = items[index];
    final quantity = item.invoiceQuantity + delta;
    if (quantity <= 0) {
      items.removeAt(index);
      return;
    }
    final line = lineOf(item);
    updateLine(index, (
      unit: line.unit,
      quantity: quantity,
      costPrice: line.costPrice,
      sellPrice: line.sellPrice,
      expiredDate: line.expiredDate,
      batchNumber: line.batchNumber,
    ));
  }

  /// The next free `BTH-00001`. Looks at the cart too, because its lines are not
  /// saved yet.
  Future<String> nextBatchNumber() async {
    final generated = RegExp(r'^BTH-(\d+)$');
    var last = await StockRepository().findLastBatchNumber();
    for (final item in items) {
      final match = generated.firstMatch(item.batchNumber ?? '');
      if (match != null) last = max(last, int.parse(match[1]!));
    }
    return 'BTH-${'${last + 1}'.padLeft(5, '0')}';
  }

  void clearCart() => items.clear();

  PurchaseProduct _build(
    PurchaseLine line, {
    required int productId,
    required int? variantId,
    required String? productName,
    required String? variantName,
  }) {
    final now = DateTime.now().toIso8601String();
    final unit = line.unit;
    return PurchaseProduct(
      // Set when the purchase is saved.
      purchaseId: 0,
      productId: productId,
      variantId: variantId,
      quantity: (line.quantity * (unit?.conversionRate ?? 1)).round(),
      costPrice: line.costPrice,
      sellPrice: line.sellPrice,
      totalCost: line.costPrice * line.quantity,
      purchaseUnitId: unit?.unitId,
      purchaseQty: unit == null ? null : line.quantity,
      batchNumber: line.batchNumber,
      expiredDate: line.expiredDate,
      createdAt: now,
      updatedAt: now,
      productName: productName,
      variantName: variantName,
      unitName: unit?.name,
      baseUnitName: _unitsOfProduct(productId).firstOrNull?.name,
    );
  }
}
