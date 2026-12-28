import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/pages/purchase/purchase_printer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Header button that prints [purchase].
class PurchasePrintButton extends StatefulWidget {
  const PurchasePrintButton({
    super.key,
    required this.purchase,
    required this.items,
  });

  final Purchase purchase;
  final Future<List<PurchaseProduct>> items;

  @override
  State<PurchasePrintButton> createState() => _PurchasePrintButtonState();
}

class _PurchasePrintButtonState extends State<PurchasePrintButton> {
  bool _isPrinting = false;

  Future<void> _print() async {
    setState(() => _isPrinting = true);
    try {
      await printPurchase(widget.purchase, await widget.items);
      Get.snackbar('success'.tr, 'print_success'.tr);
    } catch (error) {
      debugPrint('Thermal print error: $error');
      Get.snackbar('error'.tr, '${'print_failed'.tr}: $error');
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'print_receipt'.tr,
      onPressed: _isPrinting ? null : _print,
      icon: _isPrinting
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(LucideIcons.printer, size: 20),
    );
  }
}
