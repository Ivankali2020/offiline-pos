import 'package:abpos/models/product.dart';
import 'package:abpos/models/product_unit.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/product_card.dart';
import 'package:flutter/material.dart';

/// Asks which unit of a product to sell.
class UnitPickerSheet extends StatelessWidget {
  const UnitPickerSheet({super.key, required this.units, required this.stock});

  /// Smallest first.
  final List<ProductUnit> units;

  /// What is left, in base units.
  final int stock;

  /// Resolves to the tapped unit, or null when the sheet is dismissed.
  static Future<ProductUnit?> show(
    BuildContext context, {
    required Product product,
    required List<ProductUnit> units,
    required int stock,
  }) {
    return AppBottomSheet.show<ProductUnit>(
      context,
      title: product.name,
      child: UnitPickerSheet(units: units, stock: stock),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpace.sm,
      children: [for (final unit in units) _buildTile(context, unit)],
    );
  }

  Widget _buildTile(BuildContext context, ProductUnit unit) {
    final count = unit.countIn(stock);

    return AppListTile(
      title: unit.name,
      detail: unit.isBase
          ? null
          : '= ${formatForInput(unit.conversionRate)} ${units.first.name}',
      value: formatMoney(unit.sellingPrice),
      badge: StockBadge(stock: count),
      onTap: count > 0 ? () => Navigator.pop(context, unit) : null,
    );
  }
}
