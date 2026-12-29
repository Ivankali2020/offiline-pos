import 'package:abpos/controllers/cart_controller.dart';
import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/pages/cart/cart_panel.dart';
import 'package:abpos/pages/cash_register/register_gate.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:abpos/widgets/unit_picker_sheet.dart';
import 'package:abpos/widgets/variant_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The Sell tab: tap products to fill the cart, then check out.
class SellPage extends StatefulWidget {
  const SellPage({super.key});

  @override
  State<SellPage> createState() => _SellPageState();
}

class _SellPageState extends State<SellPage> {
  static const _wideWidth = 720.0;

  final _products = Get.find<ProductController>();
  final _cart = Get.find<CartController>();
  final _settings = Get.find<SettingsController>();
  final _register = Get.find<CashRegisterController>();

  /// Kept here, not in the controller, so it does not filter the Products tab.
  final _query = ''.obs;

  /// Only selling needs an open cash register.
  bool get _isRegisterClosed =>
      _settings.usesCashRegister &&
      !_register.isLoading.value &&
      _register.open.value == null;

  Future<void> _add(Product product) async {
    // Otherwise the keyboard comes back over the cart after a search.
    FocusManager.instance.primaryFocus?.unfocus();

    if (!product.hasVariant) {
      await _addInUnit(product);
      return;
    }

    final variant = await VariantPickerSheet.show(
      context,
      product: product,
      variants: _products.variantsOf(product.id),
      priceOf: (v) => _products.nextPrice(product, v),
      stockOf: (v) =>
          _products.sellableStockOf(v) - _cart.quantityOfVariant(v.id),
    );
    if (variant != null) _cart.addProduct(product, variant: variant);
  }

  Future<void> _addInUnit(Product product) async {
    final units = _products.unitsToSell(product);
    if (units.length < 2) {
      _cart.addProduct(product, unit: units.firstOrNull);
      return;
    }

    final stock =
        _products.sellableStock(product) - _cart.stockTakenFrom(product.id);
    final scanned = _findScanned(units);
    final unit = scanned != null && scanned.countIn(stock) > 0
        ? scanned
        : await UnitPickerSheet.show(
            context,
            product: product,
            units: units,
            stock: stock,
          );
    if (unit != null) _cart.addProduct(product, unit: unit);
  }

  /// The unit whose barcode was searched for. Not the base unit, because its
  /// barcode is the one of the product and may be printed on every pack.
  ProductUnit? _findScanned(List<ProductUnit> units) {
    final code = _query.value.trim().toLowerCase();
    if (code.isEmpty) return null;
    final matches = units.where(
      (unit) => unit.barcode?.trim().toLowerCase() == code,
    );
    return matches.length == 1 && !matches.single.isBase
        ? matches.single
        : null;
  }

  void _openCart() {
    AppBottomSheet.show<void>(
      context,
      title: 'cart'.tr,
      child: CartPanel(
        onCheckout: () {
          Get.back<void>();
          _checkout();
        },
      ),
    );
  }

  void _checkout() => Get.toNamed(AppRoutes.checkout);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideWidth;

        return Obx(
          () => _isRegisterClosed
              ? AppPage(title: 'tab_sell'.tr, body: const RegisterClosedView())
              : AppPage(
                  title: 'tab_sell'.tr,
                  search: AppSearch(
                    hint: 'search_products'.tr,
                    onChanged: (value) => _query.value = value,
                    canScan: true,
                    isPinned: true,
                  ),
                  bottomBar: isWide ? null : _buildCartBar(),
                  body: Column(
                    children: [
                      const RegisterOpenSinceBar(),
                      Expanded(child: isWide ? _buildWide() : _buildProducts()),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildWide() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _buildProducts()),
        const VerticalDivider(width: 1),
        SizedBox(
          width: 340,
          child: Material(
            color: AppColors.surface,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: CartPanel(onCheckout: _checkout),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProducts() {
    return Obx(
      () => ProductGrid(
        products: _products.searchProducts(_query.value),
        itemBuilder: (product) => Obx(() {
          final quantity = _cart.quantityOfProduct(product.id);
          final stock =
              _products.sellableStock(product) -
              _cart.stockTakenFrom(product.id);

          return ProductCard(
            product: product,
            stock: stock,
            price: _products.salePriceLabel(product),
            quantity: quantity,
            onTap: stock > 0 ? () => _add(product) : null,
          );
        }),
      ),
    );
  }

  Widget _buildCartBar() {
    return Obx(() {
      if (_cart.items.isEmpty) return const SizedBox.shrink();

      return AppBottomActionBar(
        summaryLabel: formatCount('item', _cart.totalQuantity),
        summaryValue: formatMoney(_cart.subTotal),
        onSummaryTap: _openCart,
        actionLabel: 'checkout'.tr,
        onPressed: _checkout,
      );
    });
  }
}
