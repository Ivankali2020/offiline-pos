import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/pages/dashboard/order_trend_chart.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_link_group.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The Home tab: how the shop did in the chosen days.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onNewSale});

  /// Opens the Sell tab.
  final VoidCallback onNewSale;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();

    return AppPage(
      title: 'dashboard'.tr,
      summary: Obx(() => AppSummary([controller.range.value.label])),
      actions: [
        Obx(
          () => AppFilterButton(
            count: controller.activeFilterCount,
            onPressed: () => DateFilterSheet.show(
              context,
              initial: controller.range.value,
              onApply: controller.applyRange,
            ),
          ),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          AppQuickActions(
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
                onTap: () => Get.toNamed(
                  AppRoutes.expenses,
                  arguments: {'openForm': true},
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Obx(
            () => AppStatGrid({
              'total_sales'.tr: formatMoney(controller.filteredSales.value),
              'gross_profit'.tr: formatMoney(controller.filteredProfit.value),
              'expenses'.tr: formatMoney(controller.filteredExpenses.value),
            }),
          ),
          const SizedBox(height: AppSpace.sm),
          AppSection(
            title: 'order_chart'.tr,
            child: Obx(
              () =>
                  OrderTrendChart(points: controller.orderTrendPoints.toList()),
            ),
          ),
        ],
      ),
    );
  }
}
