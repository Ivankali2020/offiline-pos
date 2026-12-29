import 'package:abpos/controllers/product_controller.dart';
import 'package:abpos/pages/product/product_guide_example.dart';
import 'package:abpos/pages/product/product_unit_row.dart';
import 'package:abpos/pages/product/variant_row.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Explains how to fill in the product form, with an example for each kind of
/// shop.
class ProductGuidePage extends StatelessWidget {
  const ProductGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppGuidePage(
      title: 'guide_title'.tr,
      sections: [
        GuideSteps(
          title: 'guide_steps'.tr,
          steps: [
            'guide_step_name'.tr,
            'guide_step_type'.tr,
            'guide_step_stock'.tr,
            'guide_step_save'.tr,
          ],
        ),
        GuideTopics(
          title: 'guide_choose'.tr,
          topics: [
            (
              icon: LucideIcons.tag,
              name: 'guide_one_price'.tr,
              text: 'guide_one_price_text'.tr,
            ),
            (
              icon: LucideIcons.boxes,
              name: 'units'.tr,
              text: 'guide_units_text'.tr,
            ),
            (
              icon: LucideIcons.palette,
              name: 'variants'.tr,
              text: 'guide_variants_text'.tr,
            ),
            (
              icon: LucideIcons.info,
              name: 'attributes'.tr,
              text: 'guide_attributes_text'.tr,
            ),
          ],
        ),
      ],
      examples: {
        for (final example in ProductGuideExample.all)
          example.shop.tr: _ExampleCard(example),
      },
      notes: [
        'guide_note_base'.tr,
        'guide_note_both'.tr,
        'guide_note_whole'.tr,
        if (Get.find<ProductController>().usesBatches) 'guide_note_batches'.tr,
      ],
    );
  }
}

/// The product of an example, with the same names and rows as in the form.
class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.example);

  final ProductGuideExample example;

  @override
  Widget build(BuildContext context) {
    final ProductGuideExample(
      :attribute,
      :baseUnit,
      :buyPrice,
      :units,
      :variants,
    ) = example;

    return AppSection(
      title: example.product.tr,
      trailing: AppBadge(
        units.isNotEmpty
            ? 'units'.tr
            : variants.isNotEmpty
            ? 'variants'.tr
            : 'guide_one_price'.tr,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(example.reason.tr, style: AppText.body),
          const SizedBox(height: AppSpace.lg),
          if (variants.isNotEmpty)
            VariantList(
              rows: [
                for (final variant in variants) VariantRow(variant: variant),
              ],
            )
          else
            AppDetails({
              'base_unit'.tr: baseUnit,
              _labelInUnit('stock'): formatNumber(example.stock),
              _labelInUnit('buy_price'): formatMoney(buyPrice),
              _labelInUnit('sell_price'): formatMoney(example.sellPrice),
              if (attribute != null)
                'attributes'.tr: '${attribute.name.tr}: ${attribute.value}',
            }),
          if (units.isNotEmpty) const SizedBox(height: AppSpace.sm),
          for (final (index, unit) in units.indexed) ...[
            if (index > 0) const Divider(),
            ProductUnitRow(unit: unit, baseName: baseUnit!, buyPrice: buyPrice),
          ],
          const Divider(height: AppSpace.xl),
          GuideRow(
            icon: LucideIcons.shoppingCart,
            child: Text(_describeSale(), style: AppText.body),
          ),
        ],
      ),
    );
  }

  /// `Stock (Tablet)`, like in the form.
  String _labelInUnit(String key) =>
      example.baseUnit == null ? key.tr : '${key.tr} (${example.baseUnit})';

  /// What selling one does to the stock.
  String _describeSale() {
    if (example.variants.firstOrNull case final variant?) {
      return 'guide_sold_variant'.trParams({
        'name': variant.name!,
        'before': formatNumber(variant.stockQuantity),
        'after': formatNumber(variant.stockQuantity - 1),
      });
    }

    final before = formatNumber(example.stock);
    if (example.units.firstOrNull case final unit?) {
      return 'guide_sold_unit'.trParams({
        'unit': unit.name,
        'base': example.baseUnit!,
        'before': before,
        'after': formatNumber(example.stock - unit.conversionRate),
      });
    }
    return 'guide_sold_one'.trParams({
      'before': before,
      'after': formatNumber(example.stock - 1),
    });
  }
}
