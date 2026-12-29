import 'package:abpos/models/product.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Asks which variant of a product to add to a cart.
class VariantPickerSheet extends StatelessWidget {
  const VariantPickerSheet({
    super.key,
    required this.variants,
    required this.priceOf,
    required this.stockOf,
    required this.allowOutOfStock,
  });

  final List<Variant> variants;
  final double Function(Variant variant) priceOf;
  final int Function(Variant variant) stockOf;
  final bool allowOutOfStock;

  /// Resolves to the tapped variant, or null when the sheet is dismissed.
  static Future<Variant?> show(
    BuildContext context, {
    required Product product,
    required List<Variant> variants,
    required double Function(Variant variant) priceOf,
    required int Function(Variant variant) stockOf,
    bool allowOutOfStock = false,
  }) {
    return AppBottomSheet.show<Variant>(
      context,
      title: product.name,
      child: VariantPickerSheet(
        variants: variants,
        priceOf: priceOf,
        stockOf: stockOf,
        allowOutOfStock: allowOutOfStock,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (variants.isEmpty) return Text('no_variants'.tr);

    return Column(
      children: [
        for (final variant in variants)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: _buildTile(variant),
          ),
      ],
    );
  }

  Widget _buildTile(Variant variant) {
    final stock = stockOf(variant);
    final isOut = stock <= 0;
    final name = variant.name?.trim() ?? '';

    return AppListTile(
      title: name.isEmpty ? (variant.sku ?? '-') : name,
      value: formatMoney(priceOf(variant)),
      badge: AppBadge(
        isOut ? 'out_of_stock'.tr : 'stock_qty'.tr.replaceAll('@qty', '$stock'),
        color: isOut ? AppColors.danger : AppColors.success,
      ),
      onTap: allowOutOfStock || !isOut
          ? () => Get.back(result: variant)
          : null,
    );
  }
}
