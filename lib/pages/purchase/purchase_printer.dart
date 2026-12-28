import 'dart:io';

import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/services/receipt_printer_utils.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';

/// Prints the receipt of a purchase. Throws when the printer does not answer.
Future<void> printPurchase(
  Purchase purchase,
  List<PurchaseProduct> items,
) async {
  final image = await ScreenshotController().captureFromLongWidget(
    _buildReceipt(purchase, items),
    pixelRatio: 1.0,
    delay: const Duration(milliseconds: 100),
  );
  if (image.isEmpty) {
    throw Exception('Screenshot capture returned empty data');
  }
  final payload = await compileReceiptPayload(image);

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
}

/// The sales receipt with other labels: delivery and paid show the paid
/// amount, tax and change show what is still due.
ThermalReceiptWidget _buildReceipt(
  Purchase purchase,
  List<PurchaseProduct> items,
) {
  final settings = Get.find<SettingsController>().settings.value;
  final number = NumberFormat('#,##0', 'en_US');
  final total = number.format(purchase.totalAmount);
  final paid = number.format(purchase.paidAmount);
  final due = number.format(purchase.dueAmount);

  return ThermalReceiptWidget(
    storeName: _textOr(settings?.storeName, 'AB POS'),
    receiptHeader: _textOr(settings?.receiptHeader, 'purchase_receipt'.tr),
    receiptFooter: _textOr(
      settings?.receiptFooter,
      'stock_intake_record_saved'.tr,
    ),
    receiptPhone: (settings?.receiptPhone ?? '').trim(),
    receiptAddress: (settings?.receiptAddress ?? '').trim(),
    currencyCode: _textOr(settings?.currencyCode, 'MMK'),
    invoiceNumber: purchase.invoiceNumber,
    status: purchase.status.toUpperCase(),
    customerName: '',
    customerPhone: '',
    paymentName: '',
    dateFormatted: _formatDate(purchase.createdAt),
    items: [
      for (final item in items)
        ReceiptItem(
          name: item.productName ?? 'Product #${item.productId}',
          variant: (item.variantName ?? '').trim().isEmpty
              ? null
              : item.variantName!.trim(),
          quantity: item.quantity,
          unitPrice: item.costPrice,
          lineTotal: item.totalCost,
        ),
    ],
    subTotal: total,
    deliveryFees: paid,
    taxLabel: 'receipt_label_due'.tr,
    taxPrice: due,
    totalPrice: total,
    givenAmount: paid,
    changeAmount: due,
    note: purchase.note,
    labelInvoice: 'receipt_label_invoice'.tr,
    labelStatus: 'receipt_label_status'.tr,
    labelCustomer: 'receipt_label_customer'.tr,
    labelPhone: 'receipt_label_phone'.tr,
    labelItems: 'receipt_label_items'.tr,
    labelNoItems: 'receipt_label_no_items'.tr,
    labelSubtotal: 'receipt_label_total'.tr,
    labelDelivery: 'receipt_label_paid'.tr,
    labelTotal: 'receipt_label_total'.tr,
    labelPaid: 'receipt_label_paid'.tr,
    labelChange: 'receipt_label_due'.tr,
    labelPaidBy: '',
    labelNote: 'receipt_label_note'.tr,
    labelThankYou: purchase.isCompleted
        ? 'stock_has_been_imported'.tr
        : 'complete_this_receipt_to_import_stock'.tr,
  );
}

String _textOr(String? value, String fallback) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? fallback : text;
}

String _formatDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return 'Unknown date';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy • hh:mm a').format(parsed);
}
