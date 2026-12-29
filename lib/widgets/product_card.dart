import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/expiry.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/masonry_grid_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The product card of the product list and of both pickers.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.stock,
    required this.price,
    required this.onTap,
    this.quantity = 0,
    this.menu = const [],
    this.padding = const EdgeInsets.all(AppSpace.md),
    this.expiredDate,
  });

  final Product product;
  final int stock;
  final String price;

  /// Null shows the card as not available.
  final VoidCallback? onTap;

  /// How many are in the cart. Shown when above 0.
  final int quantity;
  final List<AppMenuItem> menu;
  final EdgeInsetsGeometry padding;

  /// Shown when given.
  final String? expiredDate;

  // Two lines of Burmese need more room than the theme gives them.
  static final _nameStyle = AppText.strong.copyWith(height: 1.6);
  static final _detailStyle = AppText.detail.copyWith(height: 1.6);

  @override
  Widget build(BuildContext context) {
    final detail = [
      product.brandName?.trim() ?? '',
      product.categoryName?.trim() ?? '',
    ].where((part) => part.isNotEmpty).join(' · ');

    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: AppCard(
        onTap: onTap,
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StockBadge(
                      stock: stock,
                      limit: product.stockThreshold,
                      unit: product.stockUnit,
                    ),
                  ),
                ),
                if (quantity > 0)
                  Badge(
                    label: Text('$quantity'),
                    backgroundColor: AppColors.primary,
                    largeSize: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: AppText.badge.withAppFont(context),
                  ),
                if (menu.isNotEmpty)
                  SizedBox.square(
                    dimension: 28,
                    child: AppMenuButton(items: menu),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _nameStyle,
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _detailStyle,
              ),
            ],
            const SizedBox(height: AppSpace.sm),
            Text(price, style: AppText.strong),
            ?_buildExpiry(),
          ],
        ),
      ),
    );
  }

  Widget? _buildExpiry() {
    final expiry = DateTime.tryParse(expiredDate?.trim() ?? '');
    if (expiry == null) return null;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child:
          expiryBadge(expiredDate) ??
          Text(
            'expires_on'.trParams({'date': formatDate(expiry)}),
            style: AppText.detail,
          ),
    );
  }
}

/// Red for an expired date, orange for one that is near, and nothing for any
/// other.
AppBadge? expiryBadge(String? date) {
  final check = ExpiryCheck(DateTime.now());
  if (check.isExpired(date)) {
    return AppBadge('expired'.tr, color: AppColors.danger);
  }
  return check.isNear(date)
      ? AppBadge('expiring_soon'.tr, color: AppColors.warning)
      : null;
}

/// How much is left: red when out of stock, orange at or below [limit].
class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.stock, this.limit = 0, this.unit});

  final int stock;
  final int limit;

  /// What [stock] counts, for products with units.
  final String? unit;

  @override
  Widget build(BuildContext context) {
    if (stock <= 0) {
      return AppBadge('out_of_stock'.tr, color: AppColors.danger);
    }
    return AppBadge(
      // The unit already says what the number is, and a card has little room.
      unit == null
          ? 'stock_qty'.tr.replaceAll('@qty', '$stock')
          : '$stock $unit',
      color: stock <= limit ? AppColors.warning : AppColors.success,
    );
  }
}

/// Products as cards, in as many columns as fit.
class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.products,
    required this.itemBuilder,
    this.spacing = AppSpace.sm,
  });

  final List<Product> products;
  final Widget Function(Product product) itemBuilder;
  final double spacing;

  static const _cardWidth = 190.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProductController>();

    return Obx(
      () => AppLoading(
        skeleton: _buildGrid(
          count: 12,
          itemBuilder: (_) => const _ProductSkeleton(),
          physics: const NeverScrollableScrollPhysics(),
        ),
        child: controller.isLoading.value
            ? null
            : products.isEmpty
            ? AppEmptyState(
                icon: LucideIcons.packageSearch,
                message: controller.products.isEmpty
                    ? 'no_products'.tr
                    : 'no_products_found'.tr,
              )
            : _buildGrid(
                count: products.length,
                itemBuilder: (index) => itemBuilder(products[index]),
              ),
      ),
    );
  }

  Widget _buildGrid({
    required int count,
    required Widget Function(int index) itemBuilder,
    ScrollPhysics? physics,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => MasonryGridView(
        physics: physics,
        // Room for the + button under the last row.
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.lg,
          AppSpace.lg,
          88,
        ),
        crossAxisCount: (constraints.maxWidth / _cardWidth).floor().clamp(2, 6),
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        itemCount: count,
        itemBuilder: (context, index) => itemBuilder(index),
      ),
    );
  }
}

/// In the place of a [ProductCard].
class _ProductSkeleton extends StatelessWidget {
  const _ProductSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonLine(AppText.badge, width: 64),
          const SizedBox(height: AppSpace.sm),
          SkeletonLine(ProductCard._nameStyle, width: 120),
          const SizedBox(height: 4),
          SkeletonLine(ProductCard._detailStyle, width: 88),
          const SizedBox(height: AppSpace.sm),
          const SkeletonLine(AppText.strong, width: 72),
        ],
      ),
    );
  }
}
