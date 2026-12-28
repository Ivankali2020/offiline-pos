import 'dart:io';
import 'dart:typed_data';

import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/order_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/services/receipt_printer_utils.dart';
import 'package:abpos/widgets/app_scaffold.dart';
import 'package:abpos/widgets/custom_app_bar.dart';
import 'package:abpos/widgets/receipt_card.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order});

  final Order order;

  /// Opens the receipt of a stored order.
  static void open(int orderId) {
    final order = Get.find<OrderController>().orders.firstWhereOrNull(
      (order) => order.id == orderId,
    );
    if (order != null) Get.to(() => OrderDetailPage(order: order));
  }

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final OrderController _controller = Get.find<OrderController>();
  final SettingsController _settingsController = Get.find<SettingsController>();
  final PaymentController _paymentController = Get.find<PaymentController>();
  final NumberFormat _currencyFormat = NumberFormat('#,##0', 'en_US');
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isPrinting = false;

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
    final theme = Theme.of(context);
    final hasSlip = (widget.order.imagePath ?? '').trim().isNotEmpty;

    return AppScaffold(
      title: 'thermal_receipt'.tr,
      appBar: CustomAppBar(
        title: 'thermal_receipt'.tr,
        subtitle: 'receipt_subtitle'.tr,
        actions: [
          IconButton(
            onPressed: _isPrinting ? null : () => _printReceipt(context),
            icon: _isPrinting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  )
                : Icon(Icons.print_rounded, color: theme.colorScheme.primary),
            tooltip: 'print_receipt'.tr,
          ),
          if (hasSlip)
            IconButton(
              onPressed: _showSlipPreview,
              icon: Icon(
                Icons.receipt_long_rounded,
                color: theme.colorScheme.primary,
              ),
              tooltip: 'payment_slip'.tr,
            ),
        ],
      ),
      backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.20,
      ),
      body: FutureBuilder<List<OrderProduct>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'unable_to_load_order'.tr,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final items = snapshot.data ?? const <OrderProduct>[];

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
                        arguments: {'order': widget.order, 'products': items},
                      ),
                      icon: const Icon(Icons.assignment_return_rounded),
                      label: Text('create_return'.tr),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFF43F5E),
                        side: const BorderSide(color: Color(0xFFF43F5E)),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text('back_to_order_history'.tr),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReceiptCard(List<OrderProduct> items) {
    final order = widget.order;

    return ReceiptCard(
      title: 'thermal_sales_receipt'.tr,
      footer: 'please_come_again'.tr,
      message: 'thank_you_purchase'.tr,
      invoiceNumber: order.invoiceNumber,
      createdAt: order.createdAt,
      facts: {
        'invoice'.tr: order.invoiceNumber,
        'status'.tr: order.status.toUpperCase(),
        'customer'.tr: _displayText(
          order.customerName,
          fallback: 'walk_in_customer'.tr,
        ),
        'phone'.tr: _displayText(
          order.customerPhone,
          fallback: 'not_provided'.tr,
        ),
      },
      items: [
        for (final item in items)
          ReceiptItem(
            name:
                item.productName ??
                'product_id_fallback'.tr.replaceAll('@id', '${item.productId}'),
            variant: item.variantName?.trim(),
            attributeSummary: _describeAttributes(item),
            quantity: item.quantity,
            unitPrice: item.price,
            lineTotal: item.price * item.quantity,
          ),
      ],
      partialTotals: [
        ReceiptTotal.money('subtotal'.tr, order.subTotal),
        ReceiptTotal.money('delivery_fee'.tr, order.deliveryFees),
        ReceiptTotal.money(
          'tax_rate'.tr.replaceAll('@tax', order.tax.toStringAsFixed(0)),
          order.taxPrice,
        ),
      ],
      total: order.totalPrice,
      payments: [
        ReceiptTotal.money('paid'.tr, order.givenAmount),
        ReceiptTotal.money(
          'change'.tr,
          order.changeAmount,
          color: Colors.green.shade700,
        ),
        ReceiptTotal('paid_by'.tr, _paymentName(order.paymentId).toUpperCase()),
      ],
      note: order.note,
    );
  }

  /// `Color: Red | Size: M`
  static String _describeAttributes(OrderProduct item) {
    return [
      for (final attribute in item.attributes ?? const [])
        if (attribute is! Map<String, dynamic>)
          '$attribute'
        else if ('${attribute['attribute'] ?? ''}' case final name
            when name.isNotEmpty)
          switch (attribute['value']) {
            null => name,
            final List<dynamic> values when values.isNotEmpty =>
              '$name: ${values.join(', ')}',
            final value => '$name: $value',
          },
    ].join(' | ');
  }

  String _displayText(String? text, {required String fallback}) {
    final value = text?.trim() ?? '';
    return value.isEmpty ? fallback : value;
  }

  String _paymentName(int? paymentId) {
    if (paymentId == null) return 'unknown'.tr;

    for (final payment in _paymentController.payments) {
      if (payment.id == paymentId) {
        final name = payment.name.trim();
        return name.isEmpty ? 'unknown'.tr : name;
      }
    }

    return 'unknown'.tr;
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    return DateFormat('dd MMM yyyy • hh:mm a').format(parsed);
  }

  // ─── Thermal Print Pipeline ─────────────────────────────────────────

  Future<void> _printReceipt(BuildContext ctx) async {
    if (_isPrinting) return;
    setState(() => _isPrinting = true);

    try {
      final order = widget.order;
      final settings = _settingsController.settings.value;
      final items = await _itemsFuture;

      final currencyCode = _displayText(
        settings?.currencyCode,
        fallback: 'MMK',
      );

      // ── Build the receipt item list ──
      final receiptItems = items.map((item) {
        final subtitleParts = <String>[];
        if ((item.variantName ?? '').trim().isNotEmpty) {
          subtitleParts.add(item.variantName!.trim());
        }
        if (item.attributes != null && item.attributes!.isNotEmpty) {
          final attrStrings = <String>[];
          for (final attr in item.attributes!) {
            if (attr is Map<String, dynamic>) {
              final name = attr['attribute']?.toString() ?? '';
              final val = attr['value'];
              if (name.isNotEmpty) {
                if (val is List && val.isNotEmpty) {
                  attrStrings.add('$name: ${val.join(', ')}');
                } else if (val != null) {
                  attrStrings.add('$name: $val');
                } else {
                  attrStrings.add(name);
                }
              }
            } else {
              attrStrings.add(attr.toString());
            }
          }
          if (attrStrings.isNotEmpty) {
            subtitleParts.add(attrStrings.join(' | '));
          }
        }

        return ReceiptItem(
          name:
              item.productName ??
              'product_id_fallback'.tr.replaceAll(
                '@id',
                item.productId.toString(),
              ),
          variant: (item.variantName ?? '').trim().isEmpty
              ? null
              : item.variantName!.trim(),
          attributeSummary: subtitleParts.length > 1
              ? subtitleParts.sublist(1).join(', ')
              : null,
          quantity: item.quantity,
          unitPrice: item.price,
          lineTotal: item.price * item.quantity,
        );
      }).toList();

      // ── Construct the print-only widget ──
      final receiptWidget = ThermalReceiptWidget(
        storeName: _displayText(settings?.storeName, fallback: 'AB POS'),
        receiptHeader: _displayText(
          settings?.receiptHeader,
          fallback: 'thermal_sales_receipt'.tr,
        ),
        receiptFooter: _displayText(
          settings?.receiptFooter,
          fallback: 'please_come_again'.tr,
        ),
        receiptPhone: (settings?.receiptPhone ?? '').trim(),
        receiptAddress: (settings?.receiptAddress ?? '').trim(),
        currencyCode: currencyCode,
        invoiceNumber: order.invoiceNumber,
        status: order.status.toUpperCase(),
        customerName: _displayText(
          order.customerName,
          fallback: 'walk_in_customer'.tr,
        ),
        customerPhone: _displayText(
          order.customerPhone,
          fallback: 'not_provided'.tr,
        ),
        paymentName: _paymentName(order.paymentId).toUpperCase(),
        dateFormatted: _formatDate(order.createdAt),
        items: receiptItems,
        subTotal: _currencyFormat.format(order.subTotal),
        deliveryFees: _currencyFormat.format(order.deliveryFees),
        taxLabel: 'tax_rate'.tr.replaceAll(
          '@tax',
          order.tax.toStringAsFixed(0),
        ),
        taxPrice: _currencyFormat.format(order.taxPrice),
        totalPrice: _currencyFormat.format(order.totalPrice),
        givenAmount: _currencyFormat.format(order.givenAmount),
        changeAmount: _currencyFormat.format(order.changeAmount),
        note: order.note,
        // Localized labels
        labelInvoice: 'receipt_label_invoice'.tr,
        labelStatus: 'receipt_label_status'.tr,
        labelCustomer: 'receipt_label_customer'.tr,
        labelPhone: 'receipt_label_phone'.tr,
        labelItems: 'receipt_label_items'.tr,
        labelNoItems: 'receipt_label_no_items'.tr,
        labelSubtotal: 'receipt_label_subtotal'.tr,
        labelDelivery: 'receipt_label_delivery'.tr,
        labelTotal: 'receipt_label_total'.tr,
        labelPaid: 'receipt_label_paid'.tr,
        labelChange: 'receipt_label_change'.tr,
        labelPaidBy: 'receipt_label_paid_by'.tr,
        labelNote: 'receipt_label_note'.tr,
        labelThankYou: 'receipt_label_thank_you'.tr,
      );

      // ── Capture to raw RGBA pixels ──
      final Uint8List imageBytes = await _screenshotController
          .captureFromLongWidget(
            receiptWidget,
            pixelRatio: 1.0,
            delay: const Duration(milliseconds: 100),
          );

      if (imageBytes.isEmpty) {
        throw Exception('Screenshot capture returned empty data');
      }

      // ── Compile ESC/POS payload ──
      final payload = await compileReceiptPayload(imageBytes);

      // ── Send over TCP to printer ──
      const printerIp = '192.168.100.130';
      const printerPort = 9100;

      final socket = await Socket.connect(
        printerIp,
        printerPort,
        timeout: const Duration(seconds: 5),
      );
      socket.add(payload);
      await socket.flush();
      await socket.close();

      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('print_success'.tr),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      debugPrint('Thermal print error: $e');
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('${'print_failed'.tr}: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
      }
    }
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
