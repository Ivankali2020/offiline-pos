import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/order.dart';
import 'package:abpos/models/order_product.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/models/receipt_paper.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:get/get.dart';

/// What was taken off the products of [order]. The order stores only its total,
/// which refunds lower too, so those of the [items] are added back.
double orderDiscount(Order order, List<OrderProduct> items) {
  final refunded = items.fold<double>(
    0,
    (sum, item) => sum + item.totalRefundedAmount,
  );
  final discount =
      order.subTotal +
      order.deliveryFees +
      order.taxPrice -
      order.totalPrice -
      refunded;
  // Less than 1 is only from rounding.
  return discount < 1 ? 0 : discount;
}

/// The printed receipt of a sale.
ThermalReceiptWidget buildOrderReceipt(Order order, List<OrderProduct> items) {
  final settings = Get.find<SettingsController>().settings.value;
  final discount = orderDiscount(order, items);

  return ThermalReceiptWidget(
    paper: settings?.paper ?? ReceiptPaper.mm80,
    storeName: textOr(settings?.storeName, 'AB POS'),
    receiptHeader: textOr(settings?.receiptHeader, 'thermal_sales_receipt'.tr),
    receiptFooter: textOr(settings?.receiptFooter, 'please_come_again'.tr),
    receiptPhone: textOr(settings?.receiptPhone, ''),
    receiptAddress: textOr(settings?.receiptAddress, ''),
    invoiceNumber: order.invoiceNumber,
    status: order.status.toUpperCase(),
    customerName: textOr(order.customerName, 'walk_in_customer'.tr),
    customerPhone: textOr(order.customerPhone, 'not_provided'.tr),
    paymentName: Get.find<PaymentController>()
        .paymentName(order.paymentId)
        .toUpperCase(),
    dateFormatted: formatReceiptDate(order.createdAt),
    items: [
      for (final item in items)
        ReceiptItem(
          name: orderProductName(item),
          variant: item.variantName?.trim(),
          // They describe the variant, so they are left out without one.
          attributeSummary: textOr(item.variantName, '').isEmpty
              ? null
              : describeAttributes(item),
          quantity: item.quantity,
          unit: item.unitName,
          unitPrice: item.price,
          lineTotal: item.price * item.quantity,
        ),
    ],
    subTotal: formatNumber(order.subTotal),
    discount: discount == 0 ? null : formatNumber(-discount),
    deliveryFees: formatNumber(order.deliveryFees),
    taxLabel: formatTaxLabel(order.tax),
    taxPrice: order.taxPrice == 0 ? null : formatNumber(order.taxPrice),
    totalPrice: formatNumber(order.totalPrice),
    givenAmount: formatNumber(order.givenAmount),
    changeAmount: formatNumber(order.changeAmount),
    note: order.note,
    labelInvoice: 'receipt_label_invoice'.tr,
    labelStatus: 'receipt_label_status'.tr,
    labelCustomer: 'receipt_label_customer'.tr,
    labelPhone: 'receipt_label_phone'.tr,
    labelItems: 'receipt_label_items'.tr,
    labelNoItems: 'receipt_label_no_items'.tr,
    labelSubtotal: 'receipt_label_subtotal'.tr,
    labelDiscount: 'discount'.tr,
    labelDelivery: 'receipt_label_delivery'.tr,
    labelTotal: 'receipt_label_total'.tr,
    labelPaid: 'receipt_label_paid'.tr,
    labelChange: 'receipt_label_change'.tr,
    labelPaidBy: 'receipt_label_paid_by'.tr,
    labelNote: 'receipt_label_note'.tr,
    labelThankYou: 'receipt_label_thank_you'.tr,
  );
}

/// The printed receipt of a purchase: the sales receipt with other labels.
/// Delivery and paid show the paid amount, tax and change show what is still
/// due.
ThermalReceiptWidget buildPurchaseReceipt(
  Purchase purchase,
  List<PurchaseProduct> items,
) {
  final settings = Get.find<SettingsController>().settings.value;
  final total = formatNumber(purchase.totalAmount);
  final paid = formatNumber(purchase.paidAmount);
  final due = formatNumber(purchase.dueAmount);

  return ThermalReceiptWidget(
    paper: settings?.paper ?? ReceiptPaper.mm80,
    storeName: textOr(settings?.storeName, 'AB POS'),
    receiptHeader: textOr(settings?.receiptHeader, 'purchase_receipt'.tr),
    receiptFooter: textOr(
      settings?.receiptFooter,
      'stock_intake_record_saved'.tr,
    ),
    receiptPhone: textOr(settings?.receiptPhone, ''),
    receiptAddress: textOr(settings?.receiptAddress, ''),
    invoiceNumber: purchase.invoiceNumber,
    status: purchase.status.toUpperCase(),
    customerName: '',
    customerPhone: '',
    paymentName: '',
    dateFormatted: formatReceiptDate(purchase.createdAt),
    items: [
      for (final item in items)
        ReceiptItem(
          name: item.productName ?? 'Product #${item.productId}',
          variant: item.variantName?.trim(),
          quantity: item.invoiceQuantity,
          unit: item.unitName,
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

/// A sales receipt with made-up products, to try out a printer.
ThermalReceiptWidget buildTestReceipt() {
  OrderProduct item(String name, double price, int quantity) => OrderProduct(
    orderId: 0,
    productId: 0,
    productName: name,
    price: price,
    discountPrice: 0,
    discount: 0,
    quantity: quantity,
    profit: 0,
    originalBuyPrice: 0,
    originalPrice: price,
    totalRefundedAmount: 0,
  );

  return buildOrderReceipt(
    Order(
      invoiceNumber: 'TEST',
      sellerId: 1,
      customerName: 'test_customer'.tr,
      status: 'test',
      subTotal: 11000,
      deliveryFees: 0,
      totalPrice: 11000,
      tax: 0,
      taxPrice: 0,
      givenAmount: 15000,
      changeAmount: 4000,
      note: 'printer_test_note'.tr,
      createdAt: DateTime.now().toIso8601String(),
    ),
    [item('sample_item'.tr, 5000, 1), item('sample_item_2'.tr, 3000, 2)],
  );
}

String orderProductName(OrderProduct item) =>
    item.productName ??
    'product_id_fallback'.tr.replaceAll('@id', '${item.productId}');

/// `Color: Red | Size: M`
String describeAttributes(OrderProduct item) {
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
