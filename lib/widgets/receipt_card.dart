import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/thermal_receipt_widget.dart';
import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One amount or text below the items of a [ReceiptCard].
class ReceiptTotal {
  const ReceiptTotal(this.label, this.value, {this.color});

  ReceiptTotal.money(this.label, double amount, {this.color})
    : value = formatNumber(amount);

  final String label;
  final String value;
  final Color? color;
}

/// The receipt of a sale or a purchase as a sheet of paper on the screen, with
/// the name and address of the shop. [ThermalReceiptWidget] is the printed one.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({
    super.key,
    required this.title,
    required this.footer,
    required this.message,
    required this.invoiceNumber,
    required this.createdAt,
    required this.facts,
    required this.items,
    this.partialTotals = const [],
    required this.total,
    required this.payments,
    this.note,
  });

  /// Used when the settings have no text for the top of a receipt.
  final String title;

  /// Used when the settings have no text for the bottom of a receipt.
  final String footer;

  /// The line above the footer.
  final String message;
  final String invoiceNumber;
  final String? createdAt;

  /// Label and value of each line above the items.
  final Map<String, String> facts;
  final List<ReceiptItem> items;

  /// What adds up to the [total].
  final List<ReceiptTotal> partialTotals;
  final double total;

  /// Below the [total], for example what was paid.
  final List<ReceiptTotal> payments;
  final String? note;

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = Get.find<SettingsController>().settings.value;
    final phone = settings?.receiptPhone?.trim() ?? '';
    final address = settings?.receiptAddress?.trim() ?? '';
    final note = this.note?.trim() ?? '';
    final base = theme.textTheme.bodyMedium?.copyWith(
      fontFamily: 'monospace',
      letterSpacing: 0.2,
      color: Colors.black87,
      height: 1.35,
    );
    final small = base?.copyWith(fontSize: 12);
    final heading = base?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: 1,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            textOr(settings?.storeName, 'AB POS'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w900,
              color: Colors.black,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            textOr(settings?.receiptHeader, title),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              color: Colors.black54,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(phone, textAlign: TextAlign.center, style: small),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(address, textAlign: TextAlign.center, style: small),
          ],
          const SizedBox(height: 4),
          Text(
            formatReceiptDate(createdAt),
            textAlign: TextAlign.center,
            style: small,
          ),
          const SizedBox(height: 12),
          const PerforatedDivider(),
          const SizedBox(height: 12),
          for (final MapEntry(key: label, :value) in facts.entries)
            _FactRow(label: label, value: value, style: base),
          const SizedBox(height: 12),
          const PerforatedDivider(),
          const SizedBox(height: 10),
          Text('items'.tr, style: heading),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Text(
              'no_order_items_found'.tr,
              style: base,
              textAlign: TextAlign.center,
            )
          else
            for (final item in items) _ItemRow(item),
          const SizedBox(height: 12),
          const PerforatedDivider(),
          const SizedBox(height: 12),
          for (final total in partialTotals) _TotalRow(total, style: base),
          if (partialTotals.isNotEmpty) const Divider(height: 20),
          _TotalRow(
            ReceiptTotal.money('total_caps'.tr, total),
            style: base,
            isEmphasis: true,
          ),
          const Divider(height: 20),
          for (final payment in payments) _TotalRow(payment, style: base),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 12),
            const PerforatedDivider(),
            const SizedBox(height: 12),
            Text('note_caps'.tr, style: heading),
            const SizedBox(height: 4),
            Text(note, style: base),
          ],
          const SizedBox(height: 12),
          const PerforatedDivider(),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: base?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            textOr(settings?.receiptFooter, footer),
            textAlign: TextAlign.center,
            style: base?.copyWith(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          const PerforatedDivider(),
          const SizedBox(height: 12),
          Center(
            child: bw.BarcodeWidget(
              barcode: bw.Barcode.code128(),
              data: invoiceNumber,
              width: 220,
              height: 60,
              drawText: true,
              style: base?.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    required this.style,
  });

  final String label;
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 84, child: Text('$label:', style: style)),
          Expanded(
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item);

  final ReceiptItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final variant = [
      item.variant,
      item.attributeSummary,
    ].nonNulls.where((text) => text.isNotEmpty).join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            variant.isEmpty ? item.name : '${item.name} ($variant)',
            style: textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.quantityLabel} x ${formatNumber(item.unitPrice)}',
                  style: textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    color: Colors.black54,
                  ),
                ),
              ),
              Text(
                formatNumber(item.lineTotal),
                style: textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow(this.total, {required this.style, this.isEmphasis = false});

  final ReceiptTotal total;
  final TextStyle? style;
  final bool isEmphasis;

  @override
  Widget build(BuildContext context) {
    final style = this.style?.copyWith(
      fontSize: isEmphasis ? 18 : null,
      fontWeight: isEmphasis ? FontWeight.w900 : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(total.label, style: style)),
          const SizedBox(width: 12),
          Text(
            total.value,
            style: style?.copyWith(
              color: total.color,
              fontWeight: isEmphasis ? null : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The dashed line between the parts of a receipt.
class PerforatedDivider extends StatelessWidget {
  const PerforatedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.maxWidth / 12).floor();
        return Row(
          children: List.generate(
            dashCount,
            (_) => Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: 2,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
