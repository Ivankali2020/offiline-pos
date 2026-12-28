import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_record_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One order of the Orders tab: who bought, how it was paid, and what it earned.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final summary = Get.find<OrderController>().summaryOf(order);
    final payment = Get.find<PaymentController>().payments.firstWhereOrNull(
      (payment) => payment.id == order.paymentId,
    );
    final time = DateTime.tryParse(order.createdAt ?? '');
    final customer = [
      order.customerName?.trim() ?? '',
      order.customerPhone?.trim() ?? '',
    ].where((text) => text.isNotEmpty).join(' · ');

    return AppRecordCard(
      title: order.invoiceNumber,
      badge: summary.refunded > 0
          ? AppBadge('refunded'.tr, color: AppColors.danger)
          : StatusBadge(order.status),
      facts: [
        if (time != null) AppFact(LucideIcons.clock, formatTime(time)),
        AppFact(LucideIcons.user, customer.isEmpty ? 'walk_in'.tr : customer),
      ],
      details: [
        if (payment != null) AppFact(LucideIcons.wallet, payment.name),
        AppFact(LucideIcons.shoppingBag, formatCount('item', summary.quantity)),
        if (summary.refunded > 0)
          AppFact(
            LucideIcons.undo2,
            '${'refunded'.tr} ${formatMoney(summary.refunded)}',
          ),
      ],
      amount: formatMoney(order.totalPrice),
      amountDetail: 'profit_amount'.trParams({
        'amount': formatMoney(summary.profit),
      }),
      onTap: _openReceipt,
      menu: [
        AppMenuItem(
          label: 'view_receipt'.tr,
          icon: LucideIcons.receipt,
          onTap: _openReceipt,
        ),
        if (summary.quantity > 0)
          AppMenuItem(
            label: 'create_return'.tr,
            icon: LucideIcons.undo2,
            onTap: _createReturn,
          ),
      ],
    );
  }

  void _openReceipt() => Get.to(() => OrderDetailPage(order: order));

  Future<void> _createReturn() async {
    final id = order.id;
    if (id == null) return;
    final products = await Get.find<OrderController>().getOrderProducts(id);
    Get.toNamed(
      AppRoutes.orderReturnCreate,
      arguments: {'order': order, 'products': products},
    );
  }
}
