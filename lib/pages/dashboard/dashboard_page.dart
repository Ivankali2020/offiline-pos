import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/pages/dashboard/dashboard_chart.dart';
import 'package:abpos/pages/dashboard/metric_card.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The Home tab: how the shop did in the chosen days, and what needs a look.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.onNewSale,
    required this.onOpenOrders,
    required this.onOpenProducts,
  });

  /// Opens the Sell tab.
  final VoidCallback onNewSale;

  /// Opens the Orders tab with the orders of these days.
  final ValueChanged<DateRange> onOpenOrders;

  /// Opens the Products tab with the products in this filter.
  final ValueChanged<StockFilter> onOpenProducts;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();

    return AppPage(
      title: 'dashboard'.tr,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          _buildQuickActions(),
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => AppDateChips(
              range: controller.range.value,
              onChanged: controller.applyRange,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => AppLoading(
              skeleton: SkeletonStats(
                count: DashboardMetric.values.length,
                hasNote: true,
              ),
              child: controller.isLoading.value
                  ? null
                  : _buildMetrics(controller),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => AppSection(
              title: controller.metric.value.label,
              child: AppLoading(
                skeleton: const SkeletonBox(height: 250),
                child: controller.isLoading.value
                    ? null
                    : _buildChart(controller),
              ),
            ),
          ),
          _StockAlert(
            filter: StockFilter.out,
            noun: 'out_of_stock',
            onTap: onOpenProducts,
          ),
          _StockAlert(
            filter: StockFilter.expiring,
            noun: 'expiring',
            onTap: onOpenProducts,
          ),
          const SizedBox(height: AppSpace.sm),
          _BestSellers(controller: controller),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return AppQuickActions(
      links: [
        AppLink(
          label: 'new_sale'.tr,
          icon: LucideIcons.shoppingCart,
          onTap: onNewSale,
        ),
        AppLink(
          label: 'quick_add_product'.tr,
          icon: LucideIcons.package,
          onTap: () => Get.toNamed(AppRoutes.productForm),
        ),
        AppLink(
          label: 'new_purchase'.tr,
          icon: LucideIcons.packagePlus,
          onTap: () => Get.toNamed(AppRoutes.purchaseCreate),
        ),
        AppLink(
          label: 'quick_add_expense'.tr,
          icon: LucideIcons.receipt,
          onTap: () =>
              Get.toNamed(AppRoutes.expenses, arguments: {'openForm': true}),
        ),
      ],
    );
  }

  Widget _buildChart(DashboardController controller) {
    return DashboardChart(
      buckets: controller.buckets.toList(),
      metric: controller.metric.value,
      onOpenOrders: (bucket) => onOpenOrders(
        DateRange(
          start: DateUtils.dateOnly(bucket.start),
          end: bucket.end,
          preset: DateRangePreset.custom,
        ),
      ),
    );
  }

  Widget _buildMetrics(DashboardController controller) {
    return AppCardGrid(
      cards: [
        for (final metric in DashboardMetric.values)
          MetricCard(
            metric: metric,
            totals: controller.totals.value,
            previous: controller.previousTotals.value,
            previousLabel: controller.range.value.previousLabel,
            isSelected: controller.metric.value == metric,
            onTap: () => controller.metric.value = metric,
          ),
      ],
    );
  }
}

/// How many products are in [filter]. Hidden when there are none.
class _StockAlert extends StatelessWidget {
  const _StockAlert({
    required this.filter,
    required this.noun,
    required this.onTap,
  });

  final StockFilter filter;

  /// For [formatCount].
  final String noun;
  final ValueChanged<StockFilter> onTap;

  @override
  Widget build(BuildContext context) {
    final products = Get.find<ProductController>();

    return Obx(() {
      final count = products.countStock(filter);
      if (count == 0) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.sm),
        child: AppCard(
          padding: const EdgeInsets.all(AppSpace.lg),
          onTap: () => onTap(filter),
          child: Row(
            children: [
              const Icon(
                LucideIcons.triangleAlert,
                size: 20,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(formatCount(noun, count), style: AppText.body),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _BestSellers extends StatelessWidget {
  const _BestSellers({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return AppSection(
      title: 'best_sellers'.tr,
      trailing: TextButton(
        onPressed: () => Get.toNamed(AppRoutes.orderProducts),
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.only(left: AppSpace.sm),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text('see_all'.tr),
      ),
      child: Obx(
        () => AppLoading(
          skeleton: const SkeletonRows(count: 5),
          child: controller.isLoading.value
              ? null
              : _buildRows(controller.bestSellers.toList()),
        ),
      ),
    );
  }

  Widget _buildRows(List<BestSeller> items) {
    if (items.isEmpty) {
      return AppEmptyState(icon: LucideIcons.package, message: 'no_data'.tr);
    }
    final most = items.first.sales;
    return Column(children: [for (final item in items) _buildRow(item, most)]);
  }

  Widget _buildRow(BestSeller item, double most) {
    return InkWell(
      onTap: () => _openProduct(item),
      borderRadius: BorderRadius.circular(AppSpace.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.name.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(formatMoney(item.sales), style: AppText.strong),
              ],
            ),
            Row(
              children: [
                // Compares the sales, which the list is also sorted by. Pieces
                // of different products, a tablet and a bottle, cannot be.
                Expanded(
                  child: LinearProgressIndicator(
                    value: most <= 0 ? 0 : item.sales / most,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: AppColors.primary,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                // The same width in every row, or the bars could not be
                // compared.
                SizedBox(
                  width: 88,
                  child: Text(
                    formatCount('pieces', item.quantity),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppText.detail,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openProduct(BestSeller item) {
    final product = Get.find<ProductController>().products.firstWhereOrNull(
      (product) => product.id == item.productId,
    );
    if (product == null) return;
    Get.toNamed(AppRoutes.productDetail, arguments: product);
  }
}
