import 'package:abpos/controllers/supplier_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/services/receipt_builder.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/receipt_card.dart';
import 'package:abpos/widgets/receipt_print_button.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The invoice of a purchase, in the design of a sales receipt.
class PurchaseInvoicePage extends StatelessWidget {
  const PurchaseInvoicePage({
    super.key,
    required this.purchase,
    required this.items,
  });

  final Purchase purchase;
  final List<PurchaseProduct> items;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'invoice'.tr,
      actions: [
        ReceiptPrintButton(
          buildReceipt: () async => buildPurchaseReceipt(purchase, items),
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: _buildReceipt(),
          ),
        ),
      ),
    );
  }

  Widget _buildReceipt() {
    final supplier = purchase.supplierName?.trim() ?? '';
    final phone =
        Get.find<SupplierController>().suppliers
            .firstWhereOrNull((supplier) => supplier.id == purchase.supplierId)
            ?.phone
            ?.trim() ??
        '';

    return ReceiptCard(
      title: 'purchase_receipt'.tr,
      footer: 'stock_intake_record_saved'.tr,
      message: purchase.isCompleted
          ? 'stock_has_been_imported'.tr
          : 'complete_this_receipt_to_import_stock'.tr,
      invoiceNumber: purchase.invoiceNumber,
      createdAt: purchase.createdAt,
      facts: {
        'invoice'.tr: purchase.invoiceNumber,
        'status'.tr: purchase.status.toUpperCase(),
        if (supplier.isNotEmpty) 'supplier_singular'.tr: supplier,
        if (phone.isNotEmpty) 'phone'.tr: phone,
      },
      items: [
        for (final item in items)
          ReceiptItem(
            name: item.productName ?? '#${item.productId}',
            variant: item.variantName?.trim(),
            quantity: item.invoiceQuantity,
            unit: item.unitName,
            unitPrice: item.costPrice,
            lineTotal: item.totalCost,
          ),
      ],
      total: purchase.totalAmount,
      payments: [
        ReceiptTotal.money('paid'.tr, purchase.paidAmount),
        ReceiptTotal.money(
          'due'.tr,
          purchase.dueAmount,
          color: purchase.dueAmount > 0 ? AppColors.warning : null,
        ),
      ],
      note: purchase.note,
    );
  }
}
