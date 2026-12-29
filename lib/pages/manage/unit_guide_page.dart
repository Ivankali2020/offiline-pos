import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// [bigger] has the size of each unit, counted in [base].
typedef _Product = ({String name, String base, Map<String, int> bigger});

/// Products of each kind of shop. The shops and the products are translation
/// keys. The units are not, because the first ones of the app are not either.
const _examples = <String, List<_Product>>{
  'guide_pharmacy': [
    (
      name: 'Biogesic 500 mg',
      base: 'Tablet',
      bigger: {'Strip': 10, 'Box': 100},
    ),
    (name: 'guide_syrup', base: 'Bottle', bigger: {'Box': 12}),
  ],
  'guide_grocery': [
    (name: 'guide_cola', base: 'Can', bigger: {'Case': 24}),
    (name: 'guide_noodles', base: 'Pack', bigger: {'Case': 30}),
  ],
  'guide_clothes': [
    (name: 'guide_socks', base: 'Pair', bigger: {'Dozen': 12}),
    (name: 'guide_handkerchief', base: 'Piece', bigger: {'Box': 6}),
  ],
  'guide_phones': [
    (name: 'guide_screen_protector', base: 'Piece', bigger: {'Box': 10}),
    (name: 'guide_battery', base: 'Piece', bigger: {'Pack': 4, 'Box': 48}),
  ],
  'guide_cosmetics': [
    (name: 'guide_shampoo', base: 'Sachet', bigger: {'Strip': 12}),
    (name: 'guide_soap', base: 'Piece', bigger: {'Pack': 3}),
  ],
  'guide_hardware': [
    (name: 'guide_wire', base: 'Metre', bigger: {'Roll': 100}),
    (name: 'guide_screws', base: 'Piece', bigger: {'Box': 200}),
  ],
};

/// Explains what units are for.
class UnitGuidePage extends StatelessWidget {
  const UnitGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppGuidePage(
      title: 'unit_guide_title'.tr,
      sections: [
        GuideTopics(
          title: 'guide_meaning'.tr,
          topics: [
            (
              icon: LucideIcons.ruler,
              name: 'base_unit'.tr,
              text: 'unit_guide_base_text'.tr,
            ),
            (
              icon: LucideIcons.boxes,
              name: 'unit_guide_bigger'.tr,
              text: 'unit_guide_bigger_text'.tr,
            ),
          ],
        ),
        GuideSteps(
          title: 'guide_how_to_use'.tr,
          steps: [
            'unit_guide_step_add'.tr,
            'unit_guide_step_base'.tr,
            'unit_guide_step_bigger'.tr,
            'unit_guide_step_sell'.tr,
          ],
        ),
      ],
      examples: {
        for (final MapEntry(key: shop, value: products) in _examples.entries)
          shop.tr: _ExampleCard(products),
      },
      notes: [
        'unit_guide_note_size'.tr,
        'unit_guide_note_single'.tr,
        'guide_note_base'.tr,
        'unit_guide_note_delete'.tr,
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.products);

  final List<_Product> products;

  @override
  Widget build(BuildContext context) {
    final units = {
      for (final product in products) ...[product.base, ...product.bigger.keys],
    };

    return AppSection(
      title: 'products'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (:name, :base, :bigger) in products) ...[
            Text(name.tr, style: AppText.strong),
            const SizedBox(height: AppSpace.sm),
            AppDetails({
              'base_unit'.tr: base,
              for (final MapEntry(key: unit, value: size) in bigger.entries)
                '1 $unit': '= $size $base',
            }),
            const Divider(height: AppSpace.xl),
          ],
          GuideRow(
            icon: LucideIcons.ruler,
            child: Text(
              'unit_guide_needed'.trParams({'units': units.join(', ')}),
              style: AppText.body,
            ),
          ),
        ],
      ),
    );
  }
}
