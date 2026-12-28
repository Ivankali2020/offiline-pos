import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/purchase_cart_controller.dart';
import 'package:abpos/models/product.dart';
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

    final picked = _cart.find(product, variant);
    final variantName = variant?.name?.trim() ?? '';
    final line = await PurchaseLineForm.show(
      context,
      title: variantName.isEmpty
          ? product.name
          : '${product.name} · $variantName',
      isNew: picked == null,
      line: (
        quantity: picked?.quantity ?? 1,
        costPrice: picked?.costPrice ?? variant?.buyPrice ?? product.buyPrice,
        sellPrice: picked?.sellPrice ?? variant?.sellPrice ?? product.sellPrice,
      ),
    );
    if (line != null) _cart.setProduct(product, variant, line);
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
