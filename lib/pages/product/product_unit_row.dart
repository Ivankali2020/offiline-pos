import 'package:abpos/models/product_unit.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One unit inside a section of the product detail or form page.
class ProductUnitRow extends StatelessWidget {
  const ProductUnitRow({
    super.key,
    required this.unit,
    required this.baseName,
    this.buyPrice,
    this.onTap,
    this.menu = const [],
  });

  final ProductUnit unit;

  /// The name of the base unit, which the size of this one is given in.
  final String baseName;

  /// What one base unit costs. Shows the profit when given.
  final double? buyPrice;
  final VoidCallback? onTap;
  final List<AppMenuItem> menu;

  @override
  Widget build(BuildContext context) {
    final barcode = unit.barcode?.trim() ?? '';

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
                spacing: 4,
                children: [
                  Text(unit.name, style: AppText.strong),
                  if (!unit.isBase)
                    Text(
                      '= ${formatForInput(unit.conversionRate)} $baseName',
                      style: AppText.detail,
                    ),
                  ?_buildProfit(),
                  // The barcode of the base unit is the one of the product.
                  if (!unit.isBase && barcode.isNotEmpty)
                    Text(barcode, style: AppText.detail),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Text(formatMoney(unit.sellingPrice), style: AppText.strong),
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

  Widget? _buildProfit() {
    final buyPrice = this.buyPrice;
    if (buyPrice == null) return null;

    final profit = unit.sellingPrice - buyPrice * unit.conversionRate;
    return Text(
      'profit_amount'.trParams({'amount': formatMoney(profit)}),
      style: AppText.detail.copyWith(
        color: profit < 0 ? AppColors.danger : null,
      ),
    );
  }
}
