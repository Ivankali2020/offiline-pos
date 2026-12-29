import 'package:abpos/controllers/order_return_controller.dart';
import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/pages/order/order_detail_page.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class OrderReturnDetailPage extends StatefulWidget {
  const OrderReturnDetailPage({super.key, required this.returnId});

  final int returnId;

  @override
  State<OrderReturnDetailPage> createState() => _OrderReturnDetailPageState();
}

class _OrderReturnDetailPageState extends State<OrderReturnDetailPage> {
  final _controller = Get.put(OrderReturnController());
  late final _return = _controller.getReturnDetail(widget.returnId);

  void _delete(OrderReturn item) {
    confirmDelete(
      context,
      title: 'delete_return'.tr,
      name: item.invoiceNumber,
      onConfirm: () async {
        await _controller.deleteReturn(item.id!);
        if (mounted) Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _return,
      builder: (context, snapshot) {
        final item = snapshot.data;

        return AppPage(
          title: item?.invoiceNumber ?? 'return_detail'.tr,
          actions: [
            if (item != null)
              IconButton(
                tooltip: 'delete'.tr,
                icon: const Icon(LucideIcons.trash2, size: 20),
                color: AppColors.danger,
                onPressed: () => _delete(item),
              ),
          ],
          body: AppLoading(
            skeleton: const _DetailSkeleton(),
            child: item != null
                ? _buildBody(item)
                : snapshot.connectionState == ConnectionState.done
                ? AppEmptyState(icon: LucideIcons.undo2, message: 'no_data'.tr)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildBody(OrderReturn item) {
    final products = item.returnProducts ?? const [];
    final customer = item.customerName?.trim() ?? '';
    final paymentId = item.paymentId;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          AppStatGrid({
            'total_refund'.tr: formatMoney(item.totalRefundAmount),
            'items'.tr: formatNumber(item.quantity),
          }),
          AppSection(
            title: 'basic_information'.tr,
            trailing: AppSmallButton(
              icon: LucideIcons.receipt,
              label: 'view_receipt'.tr,
              onPressed: () => OrderDetailPage.open(item.orderId),
            ),
            child: AppDetails({
              'date'.tr: formatDateTime(item.createdAt?.toIso8601String()),
              'original_invoice'.tr: item.originalInvoiceNumber,
              'customer'.tr: customer.isEmpty ? 'walk_in'.tr : customer,
              if (paymentId != null)
                'payment_method'.tr: Get.find<PaymentController>().paymentName(
                  paymentId,
                ),
              'restocking_decision'.tr: item.restockingDecision,
            }),
          ),
          AppSection(
            title: 'returned_items'.tr,
            child: Column(
              children: [
                for (final (index, product) in products.indexed) ...[
                  if (index > 0) const Divider(height: AppSpace.lg * 2),
                  _ReturnedItemRow(product),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          SkeletonStats(count: 2),
          AppCard(
            padding: EdgeInsets.all(AppSpace.lg),
            child: SkeletonRows(count: 3),
          ),
          AppCard(
            padding: EdgeInsets.all(AppSpace.lg),
            child: SkeletonRows(count: 2),
          ),
        ],
      ),
    );
  }
}

class _ReturnedItemRow extends StatelessWidget {
  const _ReturnedItemRow(this.product);

  final OrderReturnProduct product;

  @override
  Widget build(BuildContext context) {
    final reason = product.individualReason?.trim() ?? '';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              Text(product.label, style: AppText.strong),
              Text(
                formatPricedQuantity(
                  product.quantity,
                  product.unitRefundAmount,
                  product.unitName,
                ),
                style: AppText.detail,
              ),
              if (reason.isNotEmpty)
                Text('${'reason'.tr}: $reason', style: AppText.detail),
              product.isRestocked
                  ? AppBadge('restocked'.tr, color: AppColors.success)
                  : AppBadge('not_restocked'.tr, color: AppColors.warning),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Text(formatMoney(product.totalRefundAmount), style: AppText.strong),
      ],
    );
  }
}
