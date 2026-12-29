import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_batch.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/pages/product/batch_form.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The batches of [product] with stock, in the order they are sold. Those of
/// each variant follow each other.
class BatchSection extends StatelessWidget {
  const BatchSection({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProductController>();
    final rows = [
      if (product.hasVariant)
        for (final variant in controller.variantsOf(product.id))
          for (final batch in controller.batchesOf(product.id!, variant.id))
            _BatchRow(product: product, batch: batch, variant: variant)
      else
        for (final batch in controller.batchesOf(product.id!))
          _BatchRow(product: product, batch: batch),
    ];

    return AppSection(
      title: 'batches'.tr,
      trailing: AppGuideButton(
        title: 'batch_guide_title'.tr,
        route: AppRoutes.batchGuide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rows.isEmpty) Text('no_batches'.tr, style: AppText.detail),
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(),
            row,
          ],
          AddButton(
            label: 'add_batch'.tr,
            onPressed: () => BatchForm.show(context, product),
          ),
        ],
      ),
    );
  }
}

class _BatchRow extends StatelessWidget {
  const _BatchRow({required this.product, required this.batch, this.variant});

  final Product product;
  final ProductBatch batch;
  final Variant? variant;

  String get _quantity => formatStock(
    batch.quantityLeft,
    Get.find<ProductController>().unitsOf(product),
  );

  Future<void> _removeExpired(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'remove_expired'.tr,
      message: 'remove_expired_message'.trParams({'qty': _quantity}),
      confirmLabel: 'remove'.tr,
      isDestructive: true,
    );
    if (confirmed != true) return;
    await Get.find<ProductController>().removeExpired(batch);
  }

  @override
  Widget build(BuildContext context) {
    final expiry = DateTime.tryParse(batch.expiredDate ?? '');
    final number = batch.batchNumber?.trim() ?? '';
    final details = [
      expiry == null
          ? 'no_expiry'.tr
          : 'expires_on'.trParams({'date': formatDate(expiry)}),
      if (number.isNotEmpty) '${'batch_number'.tr}: $number',
      '${'buy_price'.tr}: ${formatMoney(batch.buyPrice)}',
    ];

    return InkWell(
      onTap: () => BatchForm.show(context, product, batch),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: Text(
                    [
                      if (variant case final variant?)
                        textOr(variant.name, variant.sku ?? '-'),
                      'stock_left'.trParams({'qty': _quantity}),
                    ].join(' · '),
                    style: AppText.strong,
                  ),
                ),
                ?expiryBadge(batch.expiredDate),
              ],
            ),
            for (final detail in details) Text(detail, style: AppText.detail),
            if (batch.isExpired(DateTime.now()))
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.sm),
                child: AppSmallButton(
                  icon: LucideIcons.packageMinus,
                  label: 'remove_expired'.tr,
                  onPressed: () => _removeExpired(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// In the place of the stock field of a form, because the stock and the expiry
/// date of a stored product or variant are changed on its batches.
class StockOnBatches extends StatelessWidget {
  const StockOnBatches({super.key, required this.label, required this.stock});

  final String label;
  final int stock;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        AppDetails({label: formatNumber(stock)}),
        Text('stock_on_batches'.tr, style: AppText.detail),
      ],
    );
  }
}
