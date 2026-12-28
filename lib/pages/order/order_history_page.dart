import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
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
      summary: Obx(() {
        final orders = controller.filteredOrders;
        final total = orders.fold(0.0, (sum, order) => sum + order.totalPrice);
        return AppSummary([
          formatCount('order', orders.length),
          formatMoney(total),
        ]);
      }),
      search: AppSearch(
        hint: 'search_invoice_no'.tr,
        onChanged: (value) => controller.invoiceFilter.value = value,
        canScan: true,
      ),
      actions: [
        Obx(
          () => AppFilterButton(
            count: controller.dateRange.value.isActive ? 1 : 0,
            onPressed: () => DateFilterSheet.show(
              context,
              initial: controller.dateRange.value,
              onApply: (range) => controller.dateRange.value = range,
            ),
          ),
        ),
      ],
      body: Column(
        children: [
          Obx(() {
            final range = controller.dateRange.value;
            return AppActiveFilters(
              filters: {
                if (range.isActive)
                  range.label: () => controller.dateRange.value = DateRange.all,
              },
            );
          }),
          Expanded(
            child: Obx(
              () => AppListView(
                items: controller.filteredOrders,
                onRefresh: controller.loadOrders,
                empty: AppEmptyState(
                  icon: LucideIcons.receipt,
                  message: controller.orders.isEmpty
                      ? 'no_orders_yet'.tr
                      : 'no_matching_orders'.tr,
                ),
                itemBuilder: (order) => _OrderTile(order: order),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final customer = order.customerName?.trim() ?? '';

    return AppListTile(
      title: order.invoiceNumber,
      detail: [
        formatDateTime(order.createdAt),
        if (customer.isNotEmpty) customer,
      ].join(' · '),
      value: formatMoney(order.totalPrice),
      badge: _buildStatus(),
      onTap: () => Get.to(() => OrderDetailPage(order: order)),
    );
  }

  /// Finished orders are the normal case, so only the others get a badge.
  Widget? _buildStatus() {
    final status = order.status.trim().toLowerCase();
    return switch (status) {
      '' || 'completed' || 'delivered' => null,
      'cancelled' => AppBadge(order.status, color: AppColors.danger),
      _ => AppBadge(order.status, color: AppColors.warning),
    };
  }
}
