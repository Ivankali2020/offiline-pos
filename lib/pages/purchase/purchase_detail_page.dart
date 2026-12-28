import 'package:abpos/controllers/purchase_controller.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/pages/purchase/purchase_printer.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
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
  bool _isPrinting = false;
  bool _isCompleting = false;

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

  Future<void> _print() async {
    setState(() => _isPrinting = true);
    try {
      await printPurchase(_purchase, await _items);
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
    return AppPage(
      title: _purchase.invoiceNumber,
      actions: [
        IconButton(
          tooltip: 'print_receipt'.tr,
          onPressed: _isPrinting ? null : _print,
          icon: _isPrinting
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(LucideIcons.printer, size: 20),
        ),
      ],
      bottomBar: _purchase.isCompleted
          ? null
          : AppBottomActionBar(
              actionIcon: LucideIcons.packageCheck,
              actionLabel: 'add_to_stock'.tr,
              onPressed: _isCompleting ? null : _complete,
            ),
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
            AppSection(
              title: 'basic_information'.tr,
              trailing: StatusBadge(_purchase.status),
              child: AppDetails({
                'date'.tr: formatDateTime(_purchase.createdAt),
                'supplier_singular'.tr: _purchase.supplierName,
                'note'.tr: _purchase.note,
              }),
            ),
            AppSection(
              title: 'items'.tr,
              child: FutureBuilder(future: _items, builder: _buildItems),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItems(
    BuildContext context,
    AsyncSnapshot<List<PurchaseProduct>> snapshot,
  ) {
    if (snapshot.hasError) {
      return Text('unable_to_load_purchase_detail'.tr, style: AppText.body);
    }
    final items = snapshot.data;
    if (items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return Text('no_purchase_items_found'.tr, style: AppText.body);
    }

    return Column(
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const Divider(height: AppSpace.lg * 2),
          _ItemRow(item),
        ],
      ],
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
                '${item.quantity} × ${formatMoney(item.costPrice)}',
                style: AppText.detail,
              ),
              if (sellPrice > 0)
                Text(
                  '${'sell_price'.tr} ${formatMoney(sellPrice)}',
                  style: AppText.detail,
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Text(formatMoney(item.totalCost), style: AppText.strong),
      ],
    );
  }
}
