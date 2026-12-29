import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_attribute_selection.dart';
import 'package:abpos/pages/product/batch_section.dart';
import 'package:abpos/pages/product/product_unit_row.dart';
import 'package:abpos/pages/product/variant_row.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Everything about one product. Needs the [Product] as route argument.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final _controller = Get.find<ProductController>();
  final _opened = Get.arguments as Product;
  List<ProductAttributeSelection> _attributes = const [];

  @override
  void initState() {
    super.initState();
    _loadAttributes();
  }

  Future<void> _loadAttributes() async {
    final id = _opened.id;
    if (id == null) return;
    final attributes = await _controller.loadAttributeSelections(id);
    if (mounted) setState(() => _attributes = attributes);
  }

  Future<void> _edit(Product product) async {
    await Get.toNamed(AppRoutes.productForm, arguments: product);
    await _loadAttributes();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // The stored product, which changes after an edit or a sale.
      final product =
          _controller.products.firstWhereOrNull(
            (product) => product.id == _opened.id,
          ) ??
          _opened;
      final description = plainText(product.description);

      return AppPage(
        title: product.name,
        actions: [
          IconButton(
            tooltip: 'edit'.tr,
            icon: const Icon(LucideIcons.pencil, size: 20),
            onPressed: () => _edit(product),
          ),
        ],
        body: ListView(
          padding: const EdgeInsets.all(AppSpace.lg),
          children: [
            _buildNumbers(product),
            const SizedBox(height: AppSpace.sm),
            AppListTile(
              title: 'stock_movement'.tr,
              icon: LucideIcons.arrowDownUp,
              badge: const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.muted,
              ),
              onTap: () =>
                  Get.toNamed(AppRoutes.stockMovement, arguments: product),
            ),
            const SizedBox(height: AppSpace.md),
            _buildDetails(product),
            ?_buildUnits(product),
            if (_controller.usesBatches) ...[
              const SizedBox(height: AppSpace.md),
              BatchSection(product: product),
            ],
            if (product.hasVariant) ...[
              const SizedBox(height: AppSpace.md),
              AppSection(
                title: 'variants'.tr,
                child: VariantList(
                  rows: [
                    for (final variant in _controller.variantsOf(product.id))
                      VariantRow(variant: variant),
                  ],
                ),
              ),
            ] else if (_attributes.isNotEmpty) ...[
              const SizedBox(height: AppSpace.md),
              AppSection(
                title: 'attributes'.tr,
                child: AppDetails(_groupAttributes()),
              ),
            ],
            if (description.isNotEmpty) ...[
              const SizedBox(height: AppSpace.md),
              AppSection(
                title: 'description'.tr,
                child: Text(description, style: AppText.body),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildNumbers(Product product) {
    final stock = [
      formatNumber(_controller.availableStock(product)),
      ?product.stockUnit,
    ].join(' ');

    return AppStatGrid({
      'sell_price'.tr: _controller.priceLabel(product),
      if (!product.hasVariant) ...{
        'buy_price'.tr: formatMoney(product.buyPrice),
        'profit'.tr: formatMoney(product.sellPrice - product.buyPrice),
      },
      'stock'.tr: stock,
    });
  }

  Widget _buildDetails(Product product) {
    final expiry = DateTime.tryParse(product.expiredDate?.trim() ?? '');
    final supplier = Get.find<SupplierController>().suppliers.firstWhereOrNull(
      (supplier) => supplier.id == product.supplierId,
    );

    return AppSection(
      title: 'basic_information'.tr,
      trailing: StockBadge(
        stock: _controller.availableStock(product),
        limit: product.stockThreshold,
        unit: product.stockUnit,
      ),
      child: AppDetails({
        'brand_singular'.tr: product.brandName,
        'category_singular'.tr: product.categoryName,
        'sku_barcode'.tr: product.sku,
        'low_stock_limit'.tr: formatNumber(product.stockThreshold),
        'expired_date'.tr: expiry == null ? null : formatDate(expiry),
        'supplier_singular'.tr: supplier?.name,
      }),
    );
  }

  Widget? _buildUnits(Product product) {
    final units = _controller.unitsOf(product);
    if (units.isEmpty) return null;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.md),
      child: AppSection(
        title: 'units'.tr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The same as the number above when there is only one unit.
            if (units.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.sm),
                child: AppDetails({
                  'stock'.tr: _controller.stockLabel(product),
                }),
              ),
            for (final (index, unit) in units.indexed) ...[
              if (index > 0) const Divider(),
              ProductUnitRow(
                unit: unit,
                baseName: units.first.name,
                buyPrice: product.buyPrice,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Values of the same attribute on one line, like `Color: Red, Blue`.
  Map<String, String> _groupAttributes() {
    final values = <String, List<String>>{};
    for (final item in _attributes) {
      final name = item.attributeName, value = item.value;
      if (name == null || value == null) continue;
      values.putIfAbsent(name.trim(), () => []).add(value);
    }
    return values.map((name, values) => MapEntry(name, values.join(', ')));
  }
}
