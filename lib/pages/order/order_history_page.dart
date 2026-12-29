import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_repository.dart';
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
      summary: Obx(
        () => AppSummary(
          _describe(controller.totals.value?.values ?? const []),
          isLoading: controller.totals.value == null,
        ),
      ),
      search: AppSearch(
        hint: 'search_orders_hint'.tr,
        onChanged: controller.search,
        canScan: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(
            () => AppDateChips(
              range: controller.dateRange,
              onChanged: controller.showRange,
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
            child: Obx(() {
              // Read here, because `Obx` does not see what the rows read.
              final totals = controller.totals.value;

              return AppDateList(
                // Another filter starts at the top again.
                key: ValueKey(controller.shownFilter.value),
                items: controller.items.toList(),
                isLoading: controller.isLoading.value,
                hasMore: controller.hasMore,
                onLoadMore: controller.loadMore,
                dateOf: (entry) => entry.order.createdAt,
                describe: (entries) {
                  final day = totals?[dayOf(entries.first.order.createdAt)];
                  return day == null ? const [] : _describe([day]);
                },
                onRefresh: controller.reload,
                empty: AppEmptyState(
                  icon: LucideIcons.receipt,
                  message: controller.isFiltered
                      ? 'no_matching_orders'.tr
                      : 'no_orders_yet'.tr,
                ),
                itemBuilder: (entry) => OrderCard(entry: entry),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// `2 orders`, `9,000 Ks` for the totals of some days.
List<String> _describe(Iterable<OrderTotals> days) => [
  formatCount('order', days.fold(0, (sum, day) => sum + day.count)),
  formatMoney(days.fold(0.0, (sum, day) => sum + day.amount)),
];
