import 'package:abpos/services/receipt_print_service.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Header button that prints the receipt from [buildReceipt].
class ReceiptPrintButton extends StatefulWidget {
  const ReceiptPrintButton({super.key, required this.buildReceipt});

  final Future<ThermalReceiptWidget> Function() buildReceipt;

  @override
  State<ReceiptPrintButton> createState() => _ReceiptPrintButtonState();
}

class _ReceiptPrintButtonState extends State<ReceiptPrintButton> {
  bool _isPrinting = false;

  Future<void> _print() async {
    setState(() => _isPrinting = true);
    try {
      await printReceipt(await widget.buildReceipt());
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
