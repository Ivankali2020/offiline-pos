import 'package:abpos/controllers/order_return_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/pages/order_return/order_return_detail_page.dart';
import 'package:abpos/pages/order_return/return_order_picker_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_date_list.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What customers brought back. The + button starts with choosing the order.
class OrderReturnPage extends StatelessWidget {
  const OrderReturnPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(OrderReturnController());

    return AppPage(
      title: 'order_returns'.tr,
      summary: Obx(
        () => AppSummary(
          _describe(controller.filteredReturns),
          isLoading: controller.isLoading.value,
        ),
      ),
      search: AppSearch(
        hint: 'search_returns_hint'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
        canScan: true,
      ),
      onAdd: () => Get.to(() => const ReturnOrderPickerPage()),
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
                items: controller.filteredReturns,
                isLoading: controller.isLoading.value,
                dateOf: (item) => item.createdAt?.toIso8601String(),
                describe: _describe,
                onRefresh: controller.loadReturns,
                empty: AppEmptyState(
                  icon: LucideIcons.undo2,
                  message: controller.returns.isEmpty
                      ? 'no_returns_yet'.tr
                      : 'no_matching_returns'.tr,
                ),
                itemBuilder: (item) => _ReturnCard(item: item),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `2 returns`, `9,000 Ks`.
List<String> _describe(List<OrderReturn> returns) => [
  formatCount('return', returns.length),
  formatMoney(returns.fold(0.0, (sum, item) => sum + item.totalRefundAmount)),
];

class _ReturnCard extends StatelessWidget {
  const _ReturnCard({required this.item});

  final OrderReturn item;

  @override
  Widget build(BuildContext context) {
    final time = item.createdAt;
    final customer = item.customerName?.trim() ?? '';
    final OrderReturn(:quantity, :restockedQuantity, :paymentId) = item;

    return AppRecordCard(
      title: item.invoiceNumber,
      facts: [
        if (time != null) AppFact(LucideIcons.clock, formatTime(time)),
        AppFact(LucideIcons.user, customer.isEmpty ? 'walk_in'.tr : customer),
      ],
      details: [
        AppFact(LucideIcons.undo2, formatCount('item', quantity)),
        if (restockedQuantity == 0)
          AppFact(LucideIcons.packageX, 'not_restocked'.tr)
        else
          AppFact(
            LucideIcons.packageCheck,
            restockedQuantity < quantity
                ? '${'restocked'.tr} $restockedQuantity/$quantity'
                : 'restocked'.tr,
          ),
        if (paymentId != null)
          AppFact(
            LucideIcons.wallet,
            Get.find<PaymentController>().paymentName(paymentId),
          ),
      ],
      amount: formatMoney(item.totalRefundAmount),
      amountDetail: 'total_refund'.tr,
      onTap: () => Get.to(() => OrderReturnDetailPage(returnId: item.id!)),
      menu: [
        AppMenuItem(
          label: 'view_receipt'.tr,
          icon: LucideIcons.receipt,
          onTap: () => OrderDetailPage.open(item.orderId),
        ),
        AppMenuItem.delete(
          () => confirmDelete(
            context,
            title: 'delete_return'.tr,
            name: item.invoiceNumber,
            onConfirm: () =>
                Get.find<OrderReturnController>().deleteReturn(item.id!),
          ),
        ),
      ],
    );
  }
}
