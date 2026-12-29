import 'package:abpos/controllers/order_list_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The first step of a return: the order that something came back from.
class ReturnOrderPickerPage extends StatelessWidget {
  const ReturnOrderPickerPage({super.key});

  /// Saving the return goes back to the list of returns.
  void _select(Order order) =>
      Get.offNamed(AppRoutes.orderReturnCreate, arguments: order);

  @override
  Widget build(BuildContext context) {
    // Not the list of the Orders tab, which would stay filtered.
    final controller = Get.put(OrderListController(onlyReturnable: true));

    return AppPage(
      title: 'select_order'.tr,
      search: AppSearch(
        hint: 'search_orders_hint'.tr,
        onChanged: controller.search,
        canScan: true,
      ),
      body: Obx(() {
        // Read here, because `Obx` does not see what the rows read.
        final totals = controller.totals.value;

        return AppDateList(
          // Another search starts at the top again.
          key: ValueKey(controller.shownFilter.value),
          items: controller.items.toList(),
          isLoading: controller.isLoading.value,
          hasMore: controller.hasMore,
          onLoadMore: controller.loadMore,
          skeletonCard: const SkeletonTile(),
          dateOf: (entry) => entry.order.createdAt,
          describe: (entries) {
            final day = totals?[dayOf(entries.first.order.createdAt)];
            return [if (day != null) formatCount('order', day.count)];
          },
          empty: AppEmptyState(
            icon: LucideIcons.receipt,
            message: 'no_matching_orders'.tr,
          ),
          itemBuilder: (entry) {
            final (:order, :summary) = entry;
            final customer = order.customerName?.trim() ?? '';
            return AppListTile(
              title: order.invoiceNumber,
              detail: [
                formatCount('item', summary.quantity),
                customer.isEmpty ? 'walk_in'.tr : customer,
              ].join(' · '),
              value: formatMoney(order.totalPrice),
              onTap: () => _select(order),
            );
          },
        );
      }),
    );
  }
}
