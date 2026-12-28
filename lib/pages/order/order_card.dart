import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One order of the Orders tab: who bought what, how it was paid, and what it
/// earned.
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

    return AppCard(
      onTap: _openReceipt,
      // The menu button brings its own space.
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, 4, 4, AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.invoiceNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.strong,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              _buildStatus(),
              AppMenuButton(
                items: [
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
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpace.md,
                  children: [
                    if (time != null)
                      _Fact(LucideIcons.clock, formatTime(time)),
                    _Fact(
                      LucideIcons.user,
                      customer.isEmpty ? 'walk_in'.tr : customer,
                    ),
                  ],
                ),
                if (summary.items.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    summary.items,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body,
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.sm),
                  child: Divider(),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (payment != null)
                            _Fact(LucideIcons.wallet, payment.name),
                          _Fact(
                            LucideIcons.shoppingBag,
                            formatCount('item', summary.quantity),
                          ),
                          if (summary.refunded > 0)
                            _Fact(
                              LucideIcons.undo2,
                              '${'refunded'.tr} ${formatMoney(summary.refunded)}',
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatMoney(order.totalPrice),
                          style: AppText.title,
                        ),
                        Text(
                          'profit_amount'.trParams({
                            'amount': formatMoney(summary.profit),
                          }),
                          style: AppText.detail,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatus() {
    if (Get.find<OrderController>().summaryOf(order).refunded > 0) {
      return AppBadge('refunded'.tr, color: AppColors.danger);
    }
    final status = order.status.trim().toLowerCase();
    return switch (status) {
      '' => const SizedBox.shrink(),
      'completed' ||
      'delivered' => AppBadge(status.tr, color: AppColors.success),
      'cancelled' => AppBadge(status.tr, color: AppColors.danger),
      _ => AppBadge(status.tr, color: AppColors.warning),
    };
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

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.detail,
          ),
        ),
      ],
    );
  }
}
