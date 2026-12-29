import 'package:abpos/controllers/order_product_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart';
import 'package:abpos/data/repositories/order_product_repository.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Every product that was sold, by the day of its order.
class OrderProductListPage extends StatelessWidget {
  const OrderProductListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(OrderProductController());

    return AppPage(
      title: 'order_products'.tr,
      summary: Obx(() {
        final days = controller.totals.value?.values ?? const <SoldTotals>[];
        final profit = days.fold(0.0, (sum, day) => sum + day.profit);
        return AppSummary([
          ..._describe(days),
          'profit_amount'.trParams({'amount': formatMoney(profit)}),
        ], isLoading: controller.totals.value == null);
      }),
      search: AppSearch(
        hint: 'search_order_products'.tr,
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
                dateOf: (item) => item.orderedAt,
                describe: (items) {
                  final day = totals?[dayOf(items.first.orderedAt)];
                  return day == null ? const [] : _describe([day]);
                },
                onRefresh: controller.reload,
                empty: AppEmptyState(
                  icon: LucideIcons.shoppingBag,
                  message: 'no_order_products'.tr,
                ),
                itemBuilder: (item) => _SoldItemCard(item: item),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// `5 items`, `9,000 Ks` for the totals of some days.
List<String> _describe(Iterable<SoldTotals> days) => [
  formatCount('item', days.fold(0, (sum, day) => sum + day.quantity)),
  formatMoney(days.fold(0.0, (sum, day) => sum + day.amount)),
];

class _SoldItemCard extends StatelessWidget {
  const _SoldItemCard({required this.item});

  final OrderProduct item;

  @override
  Widget build(BuildContext context) {
    final time = DateTime.tryParse(item.orderedAt ?? '');
    final refunded = item.totalRefundedAmount;

    return AppRecordCard(
      title: item.label,
      badge: refunded > 0
          ? AppBadge('refunded'.tr, color: AppColors.danger)
          : null,
      facts: [
        if (time != null) AppFact(LucideIcons.clock, formatTime(time)),
        if (item.invoiceNumber != null)
          AppFact(LucideIcons.receipt, item.invoiceNumber!),
      ],
      details: [
        AppFact(
          LucideIcons.shoppingBag,
          formatPricedQuantity(item.quantity, item.price, item.unitName),
        ),
        AppFact(
          LucideIcons.package,
          '${'buy'.tr} ${formatMoney(item.originalBuyPrice)}',
        ),
        if (item.orderDiscount >= 1)
          AppFact(
            LucideIcons.badgePercent,
            '${'discount'.tr} ${formatMoney(item.orderDiscount)}',
          ),
        if (refunded > 0)
          AppFact(
            LucideIcons.undo2,
            '${'refunded'.tr} ${formatMoney(refunded)}',
          ),
      ],
      amount: formatMoney(item.total),
      amountDetail: 'profit_amount'.trParams({
        'amount': formatMoney(item.netProfit),
      }),
      amountDetailColor: item.netProfit < 0 ? AppColors.danger : null,
      onTap: () => OrderDetailPage.open(item.orderId),
    );
  }
}
