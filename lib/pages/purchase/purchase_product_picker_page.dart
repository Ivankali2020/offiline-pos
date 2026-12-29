import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/pages/purchase/purchase_line_form.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:abpos/widgets/variant_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Tap products to add them to the purchase.
class PurchaseProductPickerPage extends StatefulWidget {
  const PurchaseProductPickerPage({super.key});

  @override
  State<PurchaseProductPickerPage> createState() =>
      _PurchaseProductPickerPageState();
}

class _PurchaseProductPickerPageState extends State<PurchaseProductPickerPage> {
  final _products = Get.find<ProductController>();
  final _cart = Get.find<PurchaseCartController>();

  /// Kept here, not in the controller, so it does not filter the Products tab.
  final _query = ''.obs;

  Future<void> _pick(Product product) async {
    // Otherwise the keyboard comes back after the sheet is closed.
    FocusManager.instance.primaryFocus?.unfocus();

    Variant? variant;
    if (product.hasVariant) {
      variant = await VariantPickerSheet.show(
        context,
        product: product,
        variants: _products.variantsOf(product.id),
        priceOf: (v) => v.buyPrice,
        stockOf: (v) => v.stockQuantity,
        allowOutOfStock: true,
      );
      if (variant == null || !mounted) return;
    }

    final units = _products.unitsOf(product);
    final picked = _cart.find(product, variant);
    final unit = picked == null ? await _usualUnit(units) : null;
    if (!mounted) return;
    final variantName = variant?.name?.trim() ?? '';
    final line = await PurchaseLineForm.show(
      context,
      title: variantName.isEmpty
          ? product.name
          : '${product.name} · $variantName',
      isNew: picked == null,
      units: units,
      line: picked == null
          ? _newLine(product, variant, unit)
          : _cart.lineOf(picked),
    );
    if (line != null) _cart.setProduct(product, variant, line);
  }

  /// The unit of the last purchase, or the biggest one the first time.
  Future<ProductUnit?> _usualUnit(List<ProductUnit> units) async {
    if (units.isEmpty) return null;
    final id = await Get.find<PurchaseController>().findLastUnitId(
      units.first.productId,
    );
    return units.firstWhereOrNull((unit) => unit.unitId == id) ?? units.last;
  }

  PurchaseLine _newLine(Product product, Variant? variant, ProductUnit? unit) {
    final cost = variant?.buyPrice ?? product.buyPrice;
    return (
      unit: unit,
      quantity: 1,
      costPrice: cost * (unit?.conversionRate ?? 1),
      sellPrice: unit?.sellingPrice ?? variant?.sellPrice ?? product.sellPrice,
      expiredDate: null,
      batchNumber: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'add_products'.tr,
      search: AppSearch(
        hint: 'search_products'.tr,
        onChanged: (value) => _query.value = value,
        canScan: true,
        isPinned: true,
      ),
      bottomBar: Obx(
        () => _cart.items.isEmpty
            ? const SizedBox.shrink()
            : AppBottomActionBar(
                summaryLabel: formatCount('item', _cart.totalQuantity),
                summaryValue: formatMoney(_cart.totalAmount),
                actionLabel: 'done'.tr,
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: Obx(
        () => ProductGrid(
          products: _products.searchProducts(_query.value),
          itemBuilder: (product) => Obx(
            () => ProductCard(
              product: product,
              stock: _products.availableStock(product),
              price: '${'cost'.tr} ${_products.costLabel(product)}',
              quantity: _cart.quantityOfProduct(product.id),
              onTap: () => _pick(product),
            ),
          ),
        ),
      ),
    );
  }
}
