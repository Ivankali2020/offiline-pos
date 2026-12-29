import 'dart:io';

import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/receipt_builder.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/receipt_card.dart';
import 'package:abpos/widgets/receipt_print_button.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order});

  final Order order;

  /// Opens the receipt of a stored order.
  static Future<void> open(int orderId) async {
    final order = await Get.find<OrderController>().findOrder(orderId);
    if (order != null) Get.to(() => OrderDetailPage(order: order));
  }

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final OrderController _controller = Get.find<OrderController>();
  final PaymentController _paymentController = Get.find<PaymentController>();

  late final Future<List<OrderProduct>> _itemsFuture;

  @override
  void initState() {
    super.initState();
    _itemsFuture = widget.order.id == null
        ? Future.value(const <OrderProduct>[])
        : _controller.getOrderProducts(widget.order.id!);
  }

  @override
  Widget build(BuildContext context) {
    final hasSlip = (widget.order.imagePath ?? '').trim().isNotEmpty;

    return AppPage(
      title: 'thermal_receipt'.tr,
      actions: [
        ReceiptPrintButton(
          buildReceipt: () async =>
              buildOrderReceipt(widget.order, await _itemsFuture),
        ),
        if (hasSlip)
          IconButton(
            tooltip: 'payment_slip'.tr,
            onPressed: _showSlipPreview,
            icon: const Icon(LucideIcons.image, size: 20),
          ),
      ],
      body: FutureBuilder<List<OrderProduct>>(
        future: _itemsFuture,
        builder: (context, snapshot) => AppLoading(
          skeleton: const _ReceiptSkeleton(),
          child: snapshot.hasError
              ? _buildError()
              : snapshot.hasData
              ? _buildBody(snapshot.data!)
              : null,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'unable_to_load_order'.tr,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildBody(List<OrderProduct> items) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildReceiptCard(items),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Get.toNamed(
                  AppRoutes.orderReturnCreate,
                  arguments: widget.order,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                icon: const Icon(LucideIcons.undo2, size: 18),
                label: Text('create_return'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptCard(List<OrderProduct> items) {
    final order = widget.order;
    final discount = orderDiscount(order, items);

    return ReceiptCard(
      title: 'thermal_sales_receipt'.tr,
      footer: 'please_come_again'.tr,
      message: 'thank_you_purchase'.tr,
      invoiceNumber: order.invoiceNumber,
      createdAt: order.createdAt,
      facts: {
        'invoice'.tr: order.invoiceNumber,
        'status'.tr: order.status.toUpperCase(),
        'customer'.tr: textOr(order.customerName, 'walk_in_customer'.tr),
        'phone'.tr: textOr(order.customerPhone, 'not_provided'.tr),
      },
      items: [
        for (final item in items)
          ReceiptItem(
            name: orderProductName(item),
            variant: item.variantName?.trim(),
            attributeSummary: describeAttributes(item),
            quantity: item.quantity,
            unit: item.unitName,
            unitPrice: item.price,
            lineTotal: item.price * item.quantity,
          ),
      ],
      partialTotals: [
        ReceiptTotal.money('subtotal'.tr, order.subTotal),
        if (discount != 0) ReceiptTotal.money('discount'.tr, -discount),
        ReceiptTotal.money('delivery_fee'.tr, order.deliveryFees),
        if (order.taxPrice != 0)
          ReceiptTotal.money(formatTaxLabel(order.tax), order.taxPrice),
      ],
      total: order.totalPrice,
      payments: [
        ReceiptTotal.money('paid'.tr, order.givenAmount),
        ReceiptTotal.money(
          'change'.tr,
          order.changeAmount,
          color: Colors.green.shade700,
        ),
        ReceiptTotal(
          'paid_by'.tr,
          _paymentController.paymentName(order.paymentId).toUpperCase(),
        ),
      ],
      note: order.note,
    );
  }

  void _showSlipPreview() {
    final imagePath = widget.order.imagePath?.trim();
    if (imagePath == null || imagePath.isEmpty) return;

    Get.dialog(
      barrierColor: Colors.black.withValues(alpha: 0.88),
      Material(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                color: Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'payment_slip'.tr,
                        style: Theme.of(Get.context!).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.black,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.12),
                      ),
                      icon: const Icon(Icons.close, color: Colors.black),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Image.file(
                        File(imagePath),
                        fit: BoxFit.fitHeight,
                        errorBuilder: (context, error, stackTrace) {
                          return Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'unable_to_load_slip'.tr,
                              style: TextStyle(color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In the place of the receipt.
class _ReceiptSkeleton extends StatelessWidget {
  const _ReceiptSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: const AppCard(
            padding: EdgeInsets.all(18),
            child: Column(
              spacing: AppSpace.lg,
              children: [
                SkeletonBox(width: 160, height: 24, radius: 4),
                SkeletonBox(width: 120, height: 12, radius: 4),
                Divider(),
                SkeletonRows(count: 2),
                Divider(),
                SkeletonRows(count: 3),
                Divider(),
                SkeletonBox(width: 220, height: 60, radius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
