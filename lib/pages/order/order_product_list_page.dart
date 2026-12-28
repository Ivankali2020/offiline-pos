import 'package:abpos/controllers/order_product_controller.dart';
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
        final items = controller.filteredOrderProducts;
        final profit = items.fold(0.0, (sum, item) => sum + item.netProfit);
        return AppSummary([
          ..._describe(items),
          'profit_amount'.trParams({'amount': formatMoney(profit)}),
        ]);
      }),
      search: AppSearch(
        hint: 'search_order_products'.tr,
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
              () => controller.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : AppDateList(
                      items: controller.filteredOrderProducts,
                      dateOf: (item) => item.orderedAt,
                      describe: _describe,
                      onRefresh: controller.loadOrderProducts,
                      empty: AppEmptyState(
                        icon: LucideIcons.shoppingBag,
                        message: 'no_order_products'.tr,
                      ),
                      itemBuilder: (item) => _SoldItemCard(item: item),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `5 items`, `9,000 Ks`.
List<String> _describe(List<OrderProduct> items) => [
  formatCount('item', items.fold(0, (sum, item) => sum + item.quantity)),
  formatMoney(items.fold(0.0, (sum, item) => sum + item.total)),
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
