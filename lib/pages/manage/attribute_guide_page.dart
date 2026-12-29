import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// [chosen] is the one of the [values] that the product of the example has.
typedef _Attribute = ({String name, List<String> values, String chosen});
typedef _Example = ({String product, List<_Attribute> attributes});

/// The attributes of each kind of shop and a product that uses them. The words
/// are translation keys.
const _examples = <String, _Example>{
  'guide_pharmacy': (
    product: 'Biogesic 500 mg',
    attributes: [
      (name: 'guide_strength', values: ['250 mg', '500 mg'], chosen: '500 mg'),
      (
        name: 'attribute_guide_for',
        values: ['attribute_guide_adults', 'attribute_guide_children'],
        chosen: 'attribute_guide_adults',
      ),
    ],
  ),
  'guide_grocery': (
    product: 'guide_noodles',
    attributes: [
      (name: 'guide_size', values: ['60 g', '120 g'], chosen: '60 g'),
      (
        name: 'attribute_guide_flavour',
        values: ['attribute_guide_chicken', 'attribute_guide_spicy'],
        chosen: 'attribute_guide_chicken',
      ),
    ],
  ),
  'guide_clothes': (
    product: 'guide_tshirt',
    attributes: [
      (
        name: 'attribute_guide_material',
        values: ['attribute_guide_cotton', 'attribute_guide_polyester'],
        chosen: 'attribute_guide_cotton',
      ),
      (
        name: 'color',
        values: ['attribute_guide_red', 'attribute_guide_black'],
        chosen: 'attribute_guide_red',
      ),
    ],
  ),
  'guide_phones': (
    product: 'Galaxy A15',
    attributes: [
      (
        name: 'attribute_guide_screen',
        values: ['6.1"', '6.5"', '6.7"'],
        chosen: '6.5"',
      ),
      (
        name: 'attribute_guide_warranty',
        values: ['attribute_guide_6_months', 'attribute_guide_1_year'],
        chosen: 'attribute_guide_1_year',
      ),
    ],
  ),
  'guide_cosmetics': (
    product: 'guide_cream',
    attributes: [
      (name: 'guide_size', values: ['50 ml', '100 ml'], chosen: '50 ml'),
      (
        name: 'attribute_guide_skin',
        values: ['attribute_guide_dry', 'attribute_guide_oily'],
        chosen: 'attribute_guide_dry',
      ),
    ],
  ),
  'guide_hardware': (
    product: 'guide_wire',
    attributes: [
      (
        name: 'attribute_guide_thickness',
        values: ['1.5 mm', '2.5 mm'],
        chosen: '2.5 mm',
      ),
      (
        name: 'color',
        values: ['attribute_guide_red', 'attribute_guide_black'],
        chosen: 'attribute_guide_black',
      ),
    ],
  ),
};

/// Explains what attributes and their values are for.
class AttributeGuidePage extends StatelessWidget {
  const AttributeGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppGuidePage(
      title: 'attribute_guide_title'.tr,
      sections: [
        GuideTopics(
          title: 'guide_meaning'.tr,
          topics: [
            (
              icon: LucideIcons.listTree,
              name: 'attribute_singular'.tr,
              text: 'attribute_guide_name_text'.tr,
            ),
            (
              icon: LucideIcons.list,
              name: 'attribute_value'.tr,
              text: 'attribute_guide_value_text'.tr,
            ),
            (
              icon: LucideIcons.palette,
              name: 'attribute_type'.tr,
              text: 'attribute_guide_type_text'.tr,
            ),
          ],
        ),
        GuideSteps(
          title: 'guide_how_to_use'.tr,
          steps: [
            'attribute_guide_step_add'.tr,
            'attribute_guide_step_values'.tr,
            'attribute_guide_step_choose'.tr,
          ],
        ),
      ],
      examples: {
        for (final MapEntry(key: shop, value: example) in _examples.entries)
          shop.tr: _ExampleCards(example),
      },
      notes: [
        'attribute_guide_note_variant'.tr,
        'attribute_guide_note_where'.tr,
        'attribute_guide_note_delete'.tr,
      ],
    );
  }
}

/// The attributes as on their page, then the product as on its page.
class _ExampleCards extends StatelessWidget {
  const _ExampleCards(this.example);

  final _Example example;

  @override
  Widget build(BuildContext context) {
    final (:product, :attributes) = example;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Text('attribute_guide_on_page'.tr, style: AppText.detail),
        for (final (:name, :values, chosen: _) in attributes)
          AppListTile(
            title: name.tr,
            detail: values.map((value) => value.tr).join(', '),
            badge: name == 'color' ? AppBadge('color'.tr) : null,
          ),
        const SizedBox(height: AppSpace.sm),
        Text('attribute_guide_on_product'.tr, style: AppText.detail),
        AppSection(
          title: product.tr,
          child: AppDetails({
            for (final (:name, values: _, :chosen) in attributes)
              name.tr: chosen.tr,
          }),
        ),
      ],
    );
  }
}
