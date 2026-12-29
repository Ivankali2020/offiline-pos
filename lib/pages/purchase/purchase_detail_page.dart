import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/pages/purchase/purchase_invoice_page.dart';
import 'package:abpos/pages/purchase/purchase_payment_form.dart';
import 'package:abpos/services/receipt_builder.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/receipt_print_button.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One purchase. Its main button adds the products to the stock and updates
/// their prices.
class PurchaseDetailPage extends StatefulWidget {
  const PurchaseDetailPage({super.key, required this.purchase});

  final Purchase purchase;

  @override
  State<PurchaseDetailPage> createState() => _PurchaseDetailPageState();
}

class _PurchaseDetailPageState extends State<PurchaseDetailPage> {
  final _controller = Get.find<PurchaseController>();
  late Purchase _purchase = widget.purchase;
  late final _items = _controller.getPurchaseProducts(_purchase.id!);

  /// Null while they load.
  List<PurchasePayment>? _payments;
  bool _isCompleting = false;

  /// What was paid when the purchase was saved. It has no payment of its own.
  double _paidAtStart(List<PurchasePayment> payments) =>
      _purchase.paidAmount -
      payments.fold(0.0, (sum, payment) => sum + payment.amount);

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    final payments = await _controller.getPayments(_purchase.id!);
    if (mounted) setState(() => _payments = payments);
  }

  Future<void> _addPayment() async {
    final purchase = await PurchasePaymentForm.show(context, _purchase);
    if (purchase == null || !mounted) return;
    await _showChanged(purchase);
  }

  void _deletePayment(PurchasePayment payment) {
    confirmDelete(
      context,
      title: 'delete_payment'.tr,
      name: formatMoney(payment.amount),
      onConfirm: () async =>
          _showChanged(await _controller.deletePayment(payment)),
    );
  }

  /// Paid amount and payments change together, or [_paidAtStart] is wrong for a
  /// moment.
  Future<void> _showChanged(Purchase? purchase) async {
    final payments = await _controller.getPayments(_purchase.id!);
    if (!mounted) return;
    setState(() {
      _purchase = purchase ?? _purchase;
      _payments = payments;
    });
  }

  Future<void> _complete() async {
    setState(() => _isCompleting = true);
    try {
      final purchase = await _controller.completePurchase(_purchase.id!);
      if (!mounted) return;
      setState(() => _purchase = purchase ?? _purchase);
      Get.snackbar('completed'.tr, 'stock_imported_success'.tr);
    } catch (error, stack) {
      debugPrint('Completing the purchase failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: _purchase.invoiceNumber,
      actions: [
        ReceiptPrintButton(
          buildReceipt: () async =>
              buildPurchaseReceipt(_purchase, await _items),
        ),
      ],
      bottomBar: _buildMainButton(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            AppStatGrid({
              'total_purchase'.tr: formatMoney(_purchase.totalAmount),
              'items'.tr: formatNumber(_purchase.totalQuantity),
              'paid'.tr: formatMoney(_purchase.paidAmount),
              'due'.tr: formatMoney(_purchase.dueAmount),
            }),
            if (_purchase.paidAmount > 0 || _purchase.dueAmount > 0)
              _buildPayments(),
            AppSection(
              title: 'basic_information'.tr,
              trailing: StatusBadge(_purchase.status),
              child: AppDetails({
                'date'.tr: formatDateTime(_purchase.createdAt),
                'supplier_singular'.tr: _purchase.supplierName,
                'note'.tr: _purchase.note,
              }),
            ),
            FutureBuilder(future: _items, builder: _buildItems),
          ],
        ),
      ),
    );
  }

  /// First the stock, then what is left to pay.
  Widget? _buildMainButton() {
    if (!_purchase.isCompleted) {
      return AppBottomActionBar(
        actionIcon: LucideIcons.packageCheck,
        actionLabel: 'add_to_stock'.tr,
        onPressed: _isCompleting ? null : _complete,
      );
    }
    if (_purchase.dueAmount > 0) {
      return AppBottomActionBar(
        actionIcon: LucideIcons.wallet,
        actionLabel: 'record_payment'.tr,
        onPressed: _addPayment,
      );
    }
    return null;
  }

  Widget _buildPayments() {
    final payments = _payments;

    return AppSection(
      title: 'payment_history'.tr,
      child: AppLoading(
        skeleton: const SkeletonRows(count: 1),
        child: payments == null ? null : _buildPaymentRows(payments),
      ),
    );
  }

  Widget _buildPaymentRows(List<PurchasePayment> payments) {
    final paidAtStart = _paidAtStart(payments);
    final rows = [
      // Decimals can leave a tiny rest.
      if (paidAtStart >= 0.01)
        _PaymentRow(
          date: _purchase.createdAt,
          amount: paidAtStart,
          paymentId: _purchase.paymentId,
          hasButtonSpace: payments.isNotEmpty,
        ),
      for (final payment in payments)
        _PaymentRow(
          date: payment.createdAt,
          amount: payment.amount,
          paymentId: payment.paymentId,
          onDelete: () => _deletePayment(payment),
        ),
    ];
    // Paid later, but the stock button takes the main place.
    final hasOwnButton = !_purchase.isCompleted && _purchase.dueAmount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rows.isEmpty) Text('no_payments_yet'.tr, style: AppText.detail),
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(),
          row,
        ],
        if (hasOwnButton) ...[
          const SizedBox(height: AppSpace.sm),
          AddButton(label: 'record_payment'.tr, onPressed: _addPayment),
        ],
      ],
    );
  }

  Widget _buildItems(
    BuildContext context,
    AsyncSnapshot<List<PurchaseProduct>> snapshot,
  ) {
    final items = snapshot.data;

    return AppSection(
      title: 'items'.tr,
      trailing: items == null || items.isEmpty
          ? null
          : AppSmallButton(
              icon: LucideIcons.receiptText,
              label: 'view_invoice'.tr,
              onPressed: () => Get.to(
                () => PurchaseInvoicePage(purchase: _purchase, items: items),
              ),
            ),
      child: AppLoading(
        skeleton: const SkeletonRows(count: 3),
        child: snapshot.hasError
            ? Text('unable_to_load_purchase_detail'.tr, style: AppText.body)
            : items == null
            ? null
            : items.isEmpty
            ? Text('no_purchase_items_found'.tr, style: AppText.body)
            : Column(
                children: [
                  for (final (index, item) in items.indexed) ...[
                    if (index > 0) const Divider(height: AppSpace.lg * 2),
                    _ItemRow(item),
                  ],
                ],
              ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.date,
    required this.amount,
    required this.paymentId,
    this.onDelete,
    this.hasButtonSpace = false,
  });

  final String? date;
  final double amount;
  final int? paymentId;
  final VoidCallback? onDelete;

  /// Keeps the amount in line with rows that have a delete button.
  final bool hasButtonSpace;

  @override
  Widget build(BuildContext context) {
    final day = DateTime.tryParse(date ?? '');

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day == null ? 'unknown_date'.tr : formatDate(day),
                    style: AppText.body,
                  ),
                  if (paymentId != null)
                    Text(
                      Get.find<PaymentController>().paymentName(paymentId),
                      style: AppText.detail,
                    ),
                ],
              ),
            ),
          ),
          Text(formatMoney(amount), style: AppText.strong),
          if (onDelete != null)
            IconButton(
              tooltip: 'delete'.tr,
              icon: const Icon(LucideIcons.trash2, size: 18),
              color: AppColors.danger,
              onPressed: onDelete,
            )
          else if (hasButtonSpace)
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item);

  final PurchaseProduct item;

  @override
  Widget build(BuildContext context) {
    final sellPrice = item.sellPrice ?? 0;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(item.label, style: AppText.strong),
              Text(
                formatPricedQuantity(
                  item.invoiceQuantity,
                  item.costPrice,
                  item.unitName,
                ),
                style: AppText.detail,
              ),
              if (item.isInBiggerUnit)
                Text(
                  '= ${formatNumber(item.quantity)} ${item.baseUnitName ?? ''}',
                  style: AppText.detail,
                ),
              if (sellPrice > 0)
                Text(
                  '${'sell_price'.tr} ${formatMoney(sellPrice)}',
                  style: AppText.detail,
                ),
              if (item.batchLabel case final batch?)
                Text(batch, style: AppText.detail),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Text(formatMoney(item.totalCost), style: AppText.strong),
      ],
    );
  }
}
