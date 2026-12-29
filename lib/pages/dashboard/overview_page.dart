import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// All-time totals of the shop.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();

    return AppPage(
      title: 'overview'.tr,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          Obx(
            () => AppLoading(
              skeleton: const SkeletonStats(count: 9),
              child: controller.isLoadingTotals.value
                  ? null
                  : _buildTotals(controller),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotals(DashboardController controller) {
    return AppStatGrid({
      'total_sales'.tr: formatMoney(controller.totalSales.value),
      'gross_profit'.tr: formatMoney(controller.totalProfit.value),
      'expenses'.tr: formatMoney(
        controller.totalExpenses.value + controller.totalCapital.value,
      ),
      'actual_profit'.tr: formatMoney(controller.actualProfit),
      'profit_minus_expenses'.tr: formatMoney(controller.profitMinusExpenses),
      'orders'.tr: formatNumber(controller.totalOrders.value),
      'returns'.tr: formatMoney(controller.totalReturns.value),
      'total_products'.tr: formatNumber(controller.totalProducts.value),
      'stock'.tr: formatNumber(controller.productsInStock.value),
    });
  }
}
