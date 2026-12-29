import 'dart:math' as math;

import 'package:abpos/models/receipt_paper.dart';
import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';

/// Data class representing a single line item on the printed receipt.
class ReceiptItem {
  final String name;
  final String? variant;
  final String? attributeSummary;
  final int quantity;

  /// What [quantity] counts, or null for a product without units.
  final String? unit;
  final double unitPrice;
  final double lineTotal;

  const ReceiptItem({
    required this.name,
    this.variant,
    this.attributeSummary,
    required this.quantity,
    this.unit,
    required this.unitPrice,
    required this.lineTotal,
  });

  /// `2`, or `2 Strip` for a product with units.
  String get quantityLabel => [quantity, ?unit].join(' ');
}

/// A stateless widget that renders a receipt layout with one logical pixel for
/// each dot of the printer: 576 wide on 80 mm paper and 384 on 58 mm.
///
/// **Design rules enforced:**
/// - Background: `Colors.white` — no transparency, no grey.
/// - All text: `Colors.black` — never `black87`, `black54`, or any alpha.
/// - No Material chrome: no `Card`, `ElevatedButton`, `BoxShadow`,
///   `borderRadius`, or `Opacity` widgets.
/// - Monospace font throughout for pixel-deterministic column alignment.
/// - `Row` + `MainAxisAlignment.spaceBetween` for all key–value pairs.
/// - Product names inside `Expanded` with `TextOverflow.ellipsis` + `maxLines`.
class ThermalReceiptWidget extends StatelessWidget {
  const ThermalReceiptWidget({
    super.key,
    required this.paper,
    required this.storeName,
    required this.receiptHeader,
    required this.receiptFooter,
    required this.receiptPhone,
    required this.receiptAddress,
    required this.currencyCode,
    required this.invoiceNumber,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.paymentName,
    required this.dateFormatted,
    required this.items,
    required this.subTotal,
    required this.deliveryFees,
    required this.taxLabel,
    required this.taxPrice,
    required this.totalPrice,
    required this.givenAmount,
    required this.changeAmount,
    this.note,
    // Localized labels
    required this.labelInvoice,
    required this.labelStatus,
    required this.labelCustomer,
    required this.labelPhone,
    required this.labelItems,
    required this.labelNoItems,
    required this.labelSubtotal,
    required this.labelDelivery,
    required this.labelTotal,
    required this.labelPaid,
    required this.labelChange,
    required this.labelPaidBy,
    required this.labelNote,
    required this.labelThankYou,
  });

  final ReceiptPaper paper;
  final String storeName;
  final String receiptHeader;
  final String receiptFooter;
  final String receiptPhone;
  final String receiptAddress;
  final String currencyCode;
  final String invoiceNumber;
  final String status;
  final String customerName;
  final String customerPhone;
  final String paymentName;
  final String dateFormatted;
  final List<ReceiptItem> items;
  final String subTotal;
  final String deliveryFees;
  final String taxLabel;

  /// Null leaves the line out.
  final String? taxPrice;
  final String totalPrice;
  final String givenAmount;
  final String changeAmount;
  final String? note;

  // Localized labels
  final String labelInvoice;
  final String labelStatus;
  final String labelCustomer;
  final String labelPhone;
  final String labelItems;
  final String labelNoItems;
  final String labelSubtotal;
  final String labelDelivery;
  final String labelTotal;
  final String labelPaid;
  final String labelChange;
  final String labelPaidBy;
  final String labelNote;
  final String labelThankYou;

  // ─── Text styles ──────────────────────────────────────────────────────
  TextStyle _style(
    double size, {
    FontWeight? weight,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: size * paper.textScale,
      fontWeight: weight,
      color: Colors.black,
      height: 1.3,
      decoration: TextDecoration.none,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle get _base => _style(22);
  TextStyle get _storeTitle =>
      _style(36, weight: FontWeight.w900, letterSpacing: 1.0);
  TextStyle get _sectionHeader =>
      _style(24, weight: FontWeight.w800, letterSpacing: 0.8);
  TextStyle get _headerSub => _style(20);
  TextStyle get _itemName => _style(22, weight: FontWeight.w700);
  TextStyle get _itemDetail => _style(20);
  TextStyle get _totalLabel => _style(28, weight: FontWeight.w900);
  TextStyle get _footerStyle => _style(22, weight: FontWeight.w600);

  // ─── Divider ──────────────────────────────────────────────────────────
  static const String _dash = '- ';
  static final String _dividerText = _dash * 48;

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        _dividerText,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: _base.copyWith(height: 1.0),
      ),
    );
  }

  // ─── Reusable row builders ────────────────────────────────────────────
  Widget _keyValueRow(String label, String value, {TextStyle? style}) {
    final ts = style ?? _base;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:', style: ts),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool emphasis = false}) {
    final ts = emphasis ? _totalLabel : _base;
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Row(
        children: [
          // On small paper a long label gives way to the amount.
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ts,
            ),
          ),
          Text(value, style: ts),
        ],
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────
  static const double _margin = 8;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: paper.dots,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: _margin, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Store header ──
            _centeredText(storeName, _storeTitle),
            const SizedBox(height: 2),
            _centeredText(receiptHeader, _headerSub),

            if (receiptPhone.isNotEmpty) ...[
              const SizedBox(height: 1),
              _centeredText(receiptPhone, _headerSub),
            ],
            if (receiptAddress.isNotEmpty) ...[
              const SizedBox(height: 1),
              _centeredText(receiptAddress, _headerSub),
            ],

            const SizedBox(height: 1),
            _centeredText(dateFormatted, _headerSub),

            // ── Order metadata ──
            _divider(),
            _keyValueRow(labelInvoice, invoiceNumber),
            _keyValueRow(labelStatus, status),
            _keyValueRow(labelCustomer, customerName),
            _keyValueRow(labelPhone, customerPhone),

            // ── Line items ──
            _divider(),
            Text(labelItems, style: _sectionHeader),
            const SizedBox(height: 4),

            if (items.isEmpty)
              _centeredText(labelNoItems, _base)
            else
              ...items.map(_buildItemTile),

            // ── Totals ──
            _divider(),
            _summaryRow(labelSubtotal, '$currencyCode $subTotal'),
            _summaryRow(labelDelivery, '$currencyCode $deliveryFees'),
            if (taxPrice != null)
              _summaryRow(taxLabel, '$currencyCode $taxPrice'),
            const SizedBox(height: 2),
            _summaryRow(
              labelTotal,
              '$currencyCode $totalPrice',
              emphasis: true,
            ),
            const SizedBox(height: 2),
            _summaryRow(labelPaid, '$currencyCode $givenAmount'),
            _summaryRow(labelChange, '$currencyCode $changeAmount'),
            _summaryRow(labelPaidBy, paymentName),

            // ── Note (optional) ──
            if (note != null && note!.trim().isNotEmpty) ...[
              _divider(),
              Text(labelNote, style: _sectionHeader),
              const SizedBox(height: 2),
              Text(note!.trim(), style: _base),
            ],

            // ── Footer ──
            _divider(),
            _centeredText(labelThankYou, _footerStyle),
            const SizedBox(height: 2),
            _centeredText(receiptFooter, _headerSub),

            // ── Barcode ──
            _divider(),
            const SizedBox(height: 4),
            Center(
              child: bw.BarcodeWidget(
                barcode: bw.Barcode.code128(),
                data: invoiceNumber,
                width: math.min(400, paper.dots - 2 * _margin),
                height: 80,
                drawText: true,
                style: _style(18),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // ─── Item tile ────────────────────────────────────────────────────────
  Widget _buildItemTile(ReceiptItem item) {
    final detail = <String>[
      if (item.variant != null && item.variant!.isNotEmpty) item.variant!,
      if (item.attributeSummary != null && item.attributeSummary!.isNotEmpty)
        item.attributeSummary!,
    ].join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: name (ellipsized) + line total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _itemName,
                ),
              ),
              const SizedBox(width: 8),
              Text('$currencyCode ${_fmt(item.lineTotal)}', style: _itemName),
            ],
          ),

          // Row 2: variant / attributes (if any)
          if (detail.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _itemDetail,
              ),
            ),

          // Row 3: quantity × unit price
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              '${item.quantityLabel} x ${_fmt(item.unitPrice)}',
              style: _itemDetail,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────
  Widget _centeredText(String text, TextStyle style) {
    return Text(text, textAlign: TextAlign.center, style: style);
  }

  static String _fmt(double v) {
    // Thousands-separated, no decimals — matches the app's NumberFormat('#,##0')
    final parts = <String>[];
    int n = v.round().abs();
    if (n == 0) return '0';
    while (n > 0) {
      final rem = n % 1000;
      n = n ~/ 1000;
      parts.add(n > 0 ? rem.toString().padLeft(3, '0') : rem.toString());
    }
    return (v < 0 ? '-' : '') + parts.reversed.join(',');
  }
}
