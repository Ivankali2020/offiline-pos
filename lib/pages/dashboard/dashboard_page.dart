import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/pages/dashboard/dashboard_chart.dart';
import 'package:abpos/pages/dashboard/metric_card.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_link_group.dart';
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
    required this.onOpenOutOfStock,
  });

  /// Opens the Sell tab.
  final VoidCallback onNewSale;

  /// Opens the Orders tab with the orders of these days.
  final ValueChanged<DateRange> onOpenOrders;

  /// Opens the Products tab with the products that ran out.
  final VoidCallback onOpenOutOfStock;

  static const _wideWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();

    return AppPage(
      title: 'dashboard'.tr,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final best = _BestSellers(controller: controller);
          final recent = _RecentOrders(
            onSeeAll: () => onOpenOrders(DateRange.all),
          );

          return ListView(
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
              Obx(() => _buildMetrics(controller)),
              const SizedBox(height: AppSpace.sm),
              Obx(
                () => AppSection(
                  title: controller.metric.value.label,
                  child: DashboardChart(
                    buckets: controller.buckets.toList(),
                    metric: controller.metric.value,
                    onOpenOrders: (bucket) => onOpenOrders(
                      DateRange(
                        start: DateUtils.dateOnly(bucket.start),
                        end: bucket.end,
                        preset: DateRangePreset.custom,
                      ),
                    ),
                  ),
                ),
              ),
              _StockAlert(onTap: onOpenOutOfStock),
              const SizedBox(height: AppSpace.sm),
              if (constraints.maxWidth >= _wideWidth)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: best),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(child: recent),
                  ],
                )
              else ...[
                best,
                const SizedBox(height: AppSpace.sm),
                recent,
              ],
            ],
          );
        },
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

class _StockAlert extends StatelessWidget {
  const _StockAlert({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final products = Get.find<ProductController>();

    return Obx(() {
      final count = products.outOfStockCount;
      if (count == 0) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.sm),
        child: AppCard(
          padding: const EdgeInsets.all(AppSpace.lg),
          onTap: onTap,
          child: Row(
            children: [
              const Icon(
                LucideIcons.triangleAlert,
                size: 20,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  formatCount('out_of_stock', count),
                  style: AppText.body,
                ),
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
      trailing: _SeeAll(onTap: () => Get.toNamed(AppRoutes.orderProducts)),
      child: Obx(() {
        final items = controller.bestSellers;
        if (items.isEmpty) {
          return AppEmptyState(
            icon: LucideIcons.package,
            message: 'no_data'.tr,
          );
        }
        final most = items.first.quantity;
        return Column(
          children: [for (final item in items) _buildRow(item, most)],
        );
      }),
    );
  }

  Widget _buildRow(BestSeller item, int most) {
    return _Row(
      onTap: () {
        final product = Get.find<ProductController>().products.firstWhereOrNull(
          (product) => product.id == item.productId,
        );
        if (product == null) return;
        Get.toNamed(AppRoutes.productDetail, arguments: product);
      },
      title: item.name.trim(),
      value: formatMoney(item.sales),
      detail: Row(
        children: [
          // Compares the pieces, which is also what the list is sorted by.
          Expanded(
            child: LinearProgressIndicator(
              value: item.quantity / most,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: AppColors.primary,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
          // The same width in every row, or the bars could not be compared.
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
    );
  }
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrderController>();

    return AppSection(
      title: 'recent_orders'.tr,
      trailing: _SeeAll(onTap: onSeeAll),
      child: Obx(() {
        final orders = controller.orders.take(5);
        if (orders.isEmpty) {
          return AppEmptyState(
            icon: LucideIcons.receipt,
            message: 'no_orders_yet'.tr,
          );
        }
        return Column(
          children: [
            for (final order in orders)
              _Row(
                onTap: () => Get.to(() => OrderDetailPage(order: order)),
                title: switch (controller.summaryOf(order).items) {
                  '' => order.invoiceNumber,
                  final items => items,
                },
                value: formatMoney(order.totalPrice),
                detail: Text(
                  formatDateTime(order.createdAt),
                  style: AppText.detail,
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.only(left: AppSpace.sm),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text('see_all'.tr),
    );
  }
}

/// A tappable line inside a section.
class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.value,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String value;
  final Widget detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpace.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(value, style: AppText.strong),
              ],
            ),
            detail,
          ],
        ),
      ),
    );
  }
}
