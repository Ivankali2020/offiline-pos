import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/pages/dashboard/order_trend_chart.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The Home tab: how the shop did in the chosen days.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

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
