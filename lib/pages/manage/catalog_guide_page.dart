import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

typedef _Product = ({String name, String brand, String category});

/// Products of each kind of shop. The first one shares its brand with one
/// product and its category with another, which shows the difference. The shops
/// and the categories are translation keys.
const _examples = <String, List<_Product>>{
  'guide_pharmacy': [
    (
      name: 'Biogesic 500 mg',
      brand: 'Unilab',
      category: 'catalog_guide_painkillers',
    ),
    (name: 'Decolgen', brand: 'Unilab', category: 'catalog_guide_cold'),
    (
      name: 'Panadol 500 mg',
      brand: 'Haleon',
      category: 'catalog_guide_painkillers',
    ),
  ],
  'guide_grocery': [
    (name: 'Nescafé 3in1', brand: 'Nestlé', category: 'catalog_guide_coffee'),
    (name: 'KitKat', brand: 'Nestlé', category: 'catalog_guide_snacks'),
    (
      name: 'Premier Coffee Mix',
      brand: 'Premier',
      category: 'catalog_guide_coffee',
    ),
  ],
  'guide_clothes': [
    (
      name: 'Adidas T-shirt',
      brand: 'Adidas',
      category: 'catalog_guide_tshirts',
    ),
    (name: 'Adidas Samba', brand: 'Adidas', category: 'catalog_guide_shoes'),
    (
      name: 'guide_tshirt',
      brand: 'catalog_guide_no_brand',
      category: 'catalog_guide_tshirts',
    ),
  ],
  'guide_phones': [
    (name: 'Galaxy A15', brand: 'Samsung', category: 'catalog_guide_phones'),
    (
      name: 'Samsung Charger 25W',
      brand: 'Samsung',
      category: 'catalog_guide_chargers',
    ),
    (name: 'Redmi Note 13', brand: 'Xiaomi', category: 'catalog_guide_phones'),
  ],
  'guide_cosmetics': [
    (name: 'Nivea Soft', brand: 'Nivea', category: 'catalog_guide_skin'),
    (
      name: 'Nivea Roll-on',
      brand: 'Nivea',
      category: 'catalog_guide_deodorant',
    ),
    (
      name: 'Vaseline Lotion',
      brand: 'Vaseline',
      category: 'catalog_guide_skin',
    ),
  ],
  'guide_hardware': [
    (name: 'Bosch Drill', brand: 'Bosch', category: 'catalog_guide_tools'),
    (
      name: 'Bosch Drill Bit 6 mm',
      brand: 'Bosch',
      category: 'catalog_guide_bits',
    ),
    (name: 'Makita Drill', brand: 'Makita', category: 'catalog_guide_tools'),
  ],
};

/// Explains what brands and categories are for.
class CatalogGuidePage extends StatelessWidget {
  const CatalogGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppGuidePage(
      title: 'catalog_guide_title'.tr,
      sections: [
        GuideTopics(
          title: 'catalog_guide_difference'.tr,
          topics: [
            (
              icon: LucideIcons.tag,
              name: 'brand_singular'.tr,
              text: 'catalog_guide_brand_text'.tr,
            ),
            (
              icon: LucideIcons.layers,
              name: 'category_singular'.tr,
              text: 'catalog_guide_category_text'.tr,
            ),
          ],
        ),
        GuideSteps(
          title: 'guide_how_to_use'.tr,
          steps: [
            'catalog_guide_step_add'.tr,
            'catalog_guide_step_choose'.tr,
            'catalog_guide_step_find'.tr,
          ],
        ),
      ],
      examples: {
        for (final MapEntry(key: shop, value: products) in _examples.entries)
          shop.tr: _ExampleCard(products),
      },
      notes: [
        'catalog_guide_note_no_brand'.tr,
        'catalog_guide_note_twice'.tr,
        'catalog_guide_note_delete'.tr,
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.products);

  final List<_Product> products;

  @override
  Widget build(BuildContext context) {
    final (name: _, :brand, :category) = products.first;

    return AppSection(
      title: 'products'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final product in products) ...[
            Text(product.name.tr, style: AppText.strong),
            const SizedBox(height: AppSpace.sm),
            AppDetails({
              'brand_singular'.tr: product.brand.tr,
              'category_singular'.tr: product.category.tr,
            }),
            const Divider(height: AppSpace.xl),
          ],
          _buildFilter(brand, (product) => product.brand == brand),
          const SizedBox(height: AppSpace.md),
          _buildFilter(category, (product) => product.category == category),
        ],
      ),
    );
  }

  /// What the filter of the Products page finds.
  Widget _buildFilter(String name, bool Function(_Product) test) {
    return GuideRow(
      icon: LucideIcons.slidersHorizontal,
      child: Text(
        'catalog_guide_filter'.trParams({
          'name': name.tr,
          'products': formatCount('product', products.where(test).length),
        }),
        style: AppText.body,
      ),
    );
  }
}
