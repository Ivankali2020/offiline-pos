import 'package:abpos/controllers/brand_controller.dart';
import 'package:abpos/controllers/category_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/pages/product/product_filter_bottom_sheet.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The Products tab.
class ProductListPage extends StatelessWidget {
  const ProductListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProductController>();

    return AppPage(
      title: 'products'.tr,
      summary: Obx(
        () => AppSummary([
          formatCount('product', controller.filteredProducts.length),
        ], isLoading: controller.isLoading.value),
      ),
      search: AppSearch(
        hint: 'search_products'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
        canScan: true,
      ),
      actions: [
        Obx(
          () => AppFilterButton(
            count: [
              controller.selectedBrandId.value,
              controller.selectedCategoryId.value,
            ].nonNulls.length,
            onPressed: () => ProductFilterBottomSheet.show(context, controller),
          ),
        ),
      ],
      onAdd: () => Get.toNamed(AppRoutes.productForm),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() => _buildStockChips(controller)),
          Obx(() => _buildActiveFilters(controller)),
          Expanded(
            child: Obx(
              () => ProductGrid(
                products: controller.filteredProducts,
                spacing: AppSpace.md,
                itemBuilder: (product) =>
                    _buildCard(context, controller, product),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockChips(ProductController controller) {
    return AppChipRow(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        0,
      ),
      chips: [
        for (final filter in StockFilter.values)
          _StockChip(
            filter: filter,
            count: controller.countStock(filter),
            isSelected: controller.stockFilter.value == filter,
            onSelected: () => controller.stockFilter.value = filter,
          ),
      ],
    );
  }

  Widget _buildActiveFilters(ProductController controller) {
    final brandId = controller.selectedBrandId.value;
    final categoryId = controller.selectedCategoryId.value;
    final brand = Get.find<BrandController>().brands.firstWhereOrNull(
      (brand) => brand.id == brandId,
    );
    final category = Get.find<CategoryController>().categories.firstWhereOrNull(
      (category) => category.id == categoryId,
    );

    return AppActiveFilters(
      filters: {
        if (brandId != null)
          '${'brand_singular'.tr}: ${brand?.name ?? '-'}': () =>
              controller.selectedBrandId.value = null,
        if (categoryId != null)
          '${'category_singular'.tr}: ${category?.name ?? '-'}': () =>
              controller.selectedCategoryId.value = null,
      },
    );
  }

  Widget _buildCard(
    BuildContext context,
    ProductController controller,
    Product product,
  ) {
    return ProductCard(
      product: product,
      stock: controller.availableStock(product),
      price: controller.priceLabel(product),
      padding: const EdgeInsets.all(AppSpace.lg),
      expiredDate: controller.expiryOf(product),
      onTap: () => Get.toNamed(AppRoutes.productDetail, arguments: product),
      menu: [
        AppMenuItem.edit(
          () => Get.toNamed(AppRoutes.productForm, arguments: product),
        ),
        AppMenuItem.delete(
          () => confirmDelete(
            context,
            title: 'delete_product'.tr,
            name: product.name,
            onConfirm: () => controller.deleteProduct(product.id!),
          ),
        ),
      ],
    );
  }
}

/// Scrolls into view when the page opens with it, because Home also opens the
/// last one of the row.
class _StockChip extends StatefulWidget {
  const _StockChip({
    required this.filter,
    required this.count,
    required this.isSelected,
    required this.onSelected,
  });

  final StockFilter filter;
  final int count;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  State<_StockChip> createState() => _StockChipState();
}

class _StockChipState extends State<_StockChip> {
  @override
  void initState() {
    super.initState();
    if (!widget.isSelected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('${widget.filter.label} · ${formatNumber(widget.count)}'),
      selected: widget.isSelected,
      onSelected: (_) => widget.onSelected(),
    );
  }
}
