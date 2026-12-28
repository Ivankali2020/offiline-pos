import 'package:abpos/models/product.dart';
import 'package:abpos/models/variant.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildTile(context, variant),
          ),
      ],
    );
  }

  Widget _buildTile(BuildContext context, Variant variant) {
    final theme = Theme.of(context);
    final stock = stockOf(variant);
    final isOut = stock <= 0;
    final isEnabled = allowOutOfStock || !isOut;
    final name = variant.name?.trim() ?? '';

    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        enabled: isEnabled,
        onTap: () => Get.back(result: variant),
        title: Text(
          name.isEmpty ? (variant.sku ?? '-') : name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          isOut
              ? 'out_of_stock'.tr
              : 'stock_qty'.tr.replaceAll('@qty', '$stock'),
          style: TextStyle(color: isOut ? Colors.red : Colors.green),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'MMK ${priceOf(variant).toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 10),
            Icon(
              LucideIcons.plusCircle,
              size: 20,
              color: isEnabled ? theme.colorScheme.primary : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
