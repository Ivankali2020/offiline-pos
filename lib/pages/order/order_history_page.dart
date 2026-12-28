import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/pages/order/order_card.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The Orders tab.
class OrderHistoryPage extends StatelessWidget {
  const OrderHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrderController>();

    return AppPage(
      title: 'orders'.tr,
      summary: Obx(() => AppSummary(_describe(controller.filteredOrders))),
      search: AppSearch(
        hint: 'search_orders_hint'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
        canScan: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(
            () => AppDateChips(
              range: controller.dateRange.value,
              onChanged: (range) => controller.dateRange.value = range,
              hasAll: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.sm,
                AppSpace.lg,
                0,
              ),
            ),
          ),
          Expanded(
            child: Obx(
              () => AppDateList(
                items: controller.filteredOrders,
                dateOf: (order) => order.createdAt,
                describe: _describe,
                onRefresh: controller.loadOrders,
                empty: AppEmptyState(
                  icon: LucideIcons.receipt,
                  message: controller.orders.isEmpty
                      ? 'no_orders_yet'.tr
                      : 'no_matching_orders'.tr,
                ),
                itemBuilder: (order) => OrderCard(order: order),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `2 orders`, `9,000 Ks`.
List<String> _describe(List<Order> orders) => [
  formatCount('order', orders.length),
  formatMoney(orders.fold(0.0, (sum, order) => sum + order.totalPrice)),
];
