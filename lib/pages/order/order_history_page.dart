import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/pages/order/order_card.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_filters.dart';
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
              () => AppListView<Object>(
                items: _groupByDay(controller.filteredOrders),
                onRefresh: controller.loadOrders,
                empty: AppEmptyState(
                  icon: LucideIcons.receipt,
                  message: controller.orders.isEmpty
                      ? 'no_orders_yet'.tr
                      : 'no_matching_orders'.tr,
                ),
                itemBuilder: (item) => item is Order
                    ? OrderCard(order: item)
                    : _DayHeader(item as _Day),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The orders with a [_Day] before the first order of each day.
  static List<Object> _groupByDay(List<Order> orders) {
    final items = <Object>[];
    _Day? day;
    for (final order in orders) {
      final time = DateTime.tryParse(order.createdAt ?? '');
      final date = time == null ? null : DateUtils.dateOnly(time);
      if (day == null || day.date != date) {
        items.add(day = _Day(date));
      }
      day.orders.add(order);
      items.add(order);
    }
    return items;
  }
}

/// `2 orders`, `9,000 Ks`.
List<String> _describe(List<Order> orders) => [
  formatCount('order', orders.length),
  formatMoney(orders.fold(0.0, (sum, order) => sum + order.totalPrice)),
];

class _Day {
  _Day(this.date);

  final DateTime? date;
  final List<Order> orders = [];
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.day);

  final _Day day;

  @override
  Widget build(BuildContext context) {
    final date = day.date;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: Row(
        children: [
          Text(
            date == null ? 'unknown_date'.tr : formatDay(date),
            style: AppText.strong,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              _describe(day.orders).join(' · '),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.detail,
            ),
          ),
        ],
      ),
    );
  }
}
