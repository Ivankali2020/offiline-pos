import 'package:get/get.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/utils/batch_split.dart';

class CartController extends GetxController {
  final RxList<OrderProduct> items = <OrderProduct>[].obs;

  // POS Sale State

  /// Null means the moment the sale is completed.
  final Rxn<DateTime> saleDate = Rxn<DateTime>();
  final RxString customerName = ''.obs;
  final RxString customerPhone = ''.obs;
  final RxString note = ''.obs;

  // Financial State
  final RxDouble discountValue = 0.0.obs;
  final RxBool isPercentageDiscount = false.obs;
  final RxDouble deliveryFees = 0.0.obs;

  /// The tax in percent that was typed in for this sale. Null means the default
  /// of the settings.
  final RxnDouble customTaxRate = RxnDouble();
  final RxDouble receivedAmount = 0.0.obs;

  /// Null until the checkout selects the first one.
  final RxnInt selectedPaymentId = RxnInt();
  final RxnInt selectedPaymentAccountId = RxnInt();
  final RxnString paymentImagePath = RxnString();

  /// Adds [item], or raises the quantity of the line with the same product,
  /// variant and unit.
  void addItem(OrderProduct item) {
    final index = items.indexWhere(
      (line) => _isSameStock(line, item) && line.unitName == item.unitName,
    );
    if (index >= 0) {
      items[index] = items[index].withQuantity(
        items[index].quantity + item.quantity,
      );
    } else {
      items.add(item);
    }
  }

  /// [unit] is one of `ProductController.unitsOf`, and null for a product
  /// without units.
  void addProduct(Product product, {Variant? variant, ProductUnit? unit}) {
    final rate = unit?.conversionRate ?? 1;
    final sellPrice =
        unit?.sellingPrice ?? variant?.sellPrice ?? product.sellPrice;
    final buyPrice = (variant?.buyPrice ?? product.buyPrice) * rate;
    final now = DateTime.now().toIso8601String();

    addItem(
      OrderProduct(
        orderId: 0,
        productId: product.id ?? 0,
        variantId: variant?.id,
        productName: product.name,
        variantName: variant?.name,
        attributes: null,
        price: sellPrice,
        discountPrice: sellPrice,
        discount: 0,
        quantity: 1,
        profit: sellPrice - buyPrice,
        originalBuyPrice: buyPrice,
        originalPrice: sellPrice,
        totalRefundedAmount: 0,
        unitName: unit?.name,
        conversionRate: rate,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  void updateQuantity(int index, int delta) =>
      setQuantity(index, items[index].quantity + delta);

  /// Removes the line at 0. Does nothing when there is not enough stock.
  void setQuantity(int index, int quantity) {
    final item = items[index];
    if (quantity <= 0) {
      items.removeAt(index);
      return;
    }
    final max = maxQuantity(item);
    if (max != null && quantity > item.quantity && quantity > max) return;
    items[index] = item.withQuantity(quantity);
  }

  /// How many of [item] the stock allows, with what the other lines of the same
  /// product take. Null when the product is no longer in the catalog.
  int? maxQuantity(OrderProduct item) {
    final stock = Get.find<ProductController>().stockForLine(
      item.productId,
      item.variantId,
    );
    if (stock == null) return null;
    final taken = items
        .where((line) => _isSameStock(line, item))
        .fold<int>(0, (sum, line) => sum + line.baseQuantity);
    return item.quantity + ((stock - taken) / item.conversionRate).floor();
  }

  /// Lines in different units still take from the same stock.
  static bool _isSameStock(OrderProduct a, OrderProduct b) =>
      a.productId == b.productId && a.variantId == b.variantId;

  void removeItem(OrderProduct item) {
    items.remove(item);
  }

  void clearCart() {
    items.clear();
    customerName.value = '';
    customerPhone.value = '';
    note.value = '';
    discountValue.value = 0.0;
    isPercentageDiscount.value = false;
    deliveryFees.value = 0.0;
    customTaxRate.value = null;
    receivedAmount.value = 0.0;
    selectedPaymentId.value = null;
    selectedPaymentAccountId.value = null;
    paymentImagePath.value = null;
    saleDate.value = null;
  }

  void selectPayment(int paymentId) {
    selectedPaymentId.value = paymentId;
    selectedPaymentAccountId.value = null;
  }

  void selectPaymentAccount(int? accountId) {
    selectedPaymentAccountId.value = accountId;
  }

  void setPaymentImagePath(String? path) {
    paymentImagePath.value = path;
  }

  /// What each of the [items] is sold as: one line for each price. With batch
  /// stock a line can take from two batches with different prices.
  List<List<OrderProduct>> get saleLines {
    final products = Get.find<ProductController>();
    if (!products.usesBatches) {
      return [
        for (final item in items) [item],
      ];
    }

    final split = splitByBatch(
      items,
      products.batchesOf,
      today: DateTime.now(),
    );
    return [
      for (final parts in split.parts) [for (final part in parts) part.line],
    ];
  }

  // Calculations
  double get subTotal => saleLines
      .expand((lines) => lines)
      .fold(0, (sum, line) => sum + line.price * line.quantity);

  double get discountAmount {
    if (isPercentageDiscount.value) {
      return subTotal * (discountValue.value / 100);
    }
    return discountValue.value;
  }

  double get _defaultTaxRate =>
      Get.find<SettingsController>().settings.value?.taxRate ?? 0;

  /// Whether the shop takes a tax. Without a default in the settings the
  /// checkout does not ask for one.
  bool get usesTax => _defaultTaxRate > 0;

  /// In percent.
  double get taxRate => usesTax ? customTaxRate.value ?? _defaultTaxRate : 0;

  /// Rounded, because amounts are shown and paid without decimals.
  double get taxAmount =>
      ((subTotal - discountAmount) * taxRate / 100).roundToDouble();

  double get totalAmount =>
      subTotal - discountAmount + taxAmount + deliveryFees.value;

  double get dueAmount => totalAmount - receivedAmount.value;

  int get totalQuantity =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  int quantityOfProduct(int? productId) => items
      .where((item) => item.productId == productId)
      .fold<int>(0, (sum, item) => sum + item.quantity);

  /// What the lines of a product take from its stock.
  int stockTakenFrom(int? productId) => items
      .where((item) => item.productId == productId)
      .fold<int>(0, (sum, item) => sum + item.baseQuantity);

  int quantityOfVariant(int? variantId) => items
      .where((item) => item.variantId == variantId)
      .fold<int>(0, (sum, item) => sum + item.quantity);
}
