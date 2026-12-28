import 'package:abpos/models/variant.dart';
import 'package:abpos/pages/product/attribute_fields.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One variant inside a section of the product detail or form page.
class VariantRow extends StatelessWidget {
  const VariantRow({
    super.key,
    required this.variant,
    this.onTap,
    this.menu = const [],
  });

  final Variant variant;
  final VoidCallback? onTap;
  final List<AppMenuItem> menu;

  @override
  Widget build(BuildContext context) {
    final name = variant.name?.trim() ?? '';
    final sku = variant.sku?.trim() ?? '';
    final expiry = DateTime.tryParse(variant.expiredDate?.trim() ?? '');
    final details = [
      VariantAttributes.describe(variant.attributes),
      sku,
      '${'buy_price'.tr}: ${formatMoney(variant.buyPrice)}',
      if (expiry != null) 'expires_on'.trParams({'date': formatDate(expiry)}),
    ].where((text) => text.isNotEmpty);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? '-' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.strong,
                  ),
                  for (final detail in details)
                    Text(detail, style: AppText.detail),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                Text(formatMoney(variant.sellPrice), style: AppText.strong),
                StockBadge(stock: variant.stockQuantity),
              ],
            ),
            if (menu.isNotEmpty)
              SizedBox(
                width: 40,
                height: 28,
                child: AppMenuButton(items: menu),
              ),
          ],
        ),
      ),
    );
  }
}

/// Variants under each other with a line between them.
class VariantList extends StatelessWidget {
  const VariantList({super.key, required this.rows});

  final List<VariantRow> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return Text('no_variants'.tr, style: AppText.detail);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(),
          row,
        ],
      ],
    );
  }
}
