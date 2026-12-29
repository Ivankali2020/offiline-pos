import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// [sold] is how much of the sale is sold for the [price] of this batch. Both
/// count the unit of the example, and [stock] its base unit.
typedef _Batch = ({int stock, int year, int month, double price, int sold});
typedef _Example = ({
  String product,
  String base,
  String unit,
  _Batch first,
  _Batch second,
});

/// A sale from two batches in each kind of shop, or null when its products don't
/// expire. The shops and the products are translation keys, the units are not.
const _examples = <String, _Example?>{
  'guide_pharmacy': (
    product: 'Biogesic 500 mg',
    base: 'Tablet',
    unit: 'Strip',
    first: (stock: 24, year: 2027, month: 3, price: 1300, sold: 3),
    second: (stock: 100, year: 2028, month: 12, price: 1500, sold: 1),
  ),
  'guide_grocery': (
    product: 'guide_cola',
    base: 'Can',
    unit: 'Can',
    first: (stock: 10, year: 2027, month: 2, price: 1000, sold: 10),
    second: (stock: 48, year: 2027, month: 8, price: 1200, sold: 2),
  ),
  'guide_clothes': null,
  'guide_phones': null,
  'guide_cosmetics': (
    product: 'guide_shampoo',
    base: 'Sachet',
    unit: 'Sachet',
    first: (stock: 5, year: 2027, month: 6, price: 300, sold: 5),
    second: (stock: 60, year: 2029, month: 1, price: 350, sold: 3),
  ),
  'guide_hardware': null,
};

/// Explains batch stock and turns it on or off.
class BatchGuidePage extends StatelessWidget {
  const BatchGuidePage({super.key});

  Future<bool> _change(bool isOn) async {
    await Get.find<SettingsController>().setBatchStock(isOn);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => FeatureGuide(
        name: 'batch_stock'.tr,
        isOn: Get.find<SettingsController>().usesBatches,
        turnOffMessage: 'batch_guide_turn_off_text'.tr,
        onChanged: _change,
        builder: _buildGuide,
      ),
    );
  }

  Widget _buildGuide(Widget button) {
    return AppGuidePage(
      title: 'batch_guide_title'.tr,
      bottomBar: button,
      sections: [
        GuideTopics(
          title: 'feature_guide_needed'.tr,
          topics: [
            (
              icon: LucideIcons.circleCheck,
              name: 'feature_guide_useful'.tr,
              text: 'batch_guide_useful_text'.tr,
            ),
            (
              icon: LucideIcons.circleMinus,
              name: 'feature_guide_not_needed'.tr,
              text: 'batch_guide_not_needed_text'.tr,
            ),
          ],
        ),
        GuideTopics(
          title: 'guide_meaning'.tr,
          topics: [
            (
              icon: LucideIcons.packageOpen,
              name: 'batch_guide_batch'.tr,
              text: 'batch_guide_batch_text'.tr,
            ),
            (
              icon: LucideIcons.calendarClock,
              name: 'batch_guide_sold_first'.tr,
              text: 'batch_guide_sold_first_text'.tr,
            ),
            (
              icon: LucideIcons.split,
              name: 'batch_guide_split'.tr,
              text: 'batch_guide_split_text'.tr,
            ),
          ],
        ),
        GuideSteps(
          title: 'feature_guide_how_to_use'.tr,
          steps: [
            'batch_guide_step_turn_on'.tr,
            'batch_guide_step_purchase'.tr,
            'batch_guide_step_sell'.tr,
            'batch_guide_step_expired'.tr,
          ],
        ),
      ],
      examples: {
        for (final MapEntry(key: shop, value: example) in _examples.entries)
          shop.tr: example == null
              ? const _NotNeededCard()
              : _ExampleCard(example),
      },
      notes: [
        'batch_guide_note_expired'.tr,
        'batch_guide_note_prices'.tr,
        'batch_guide_note_stock'.tr,
        'batch_guide_note_turn_off'.tr,
      ],
    );
  }
}

class _NotNeededCard extends StatelessWidget {
  const _NotNeededCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: GuideRow(
        icon: LucideIcons.circleMinus,
        child: Text('batch_guide_no_expiry'.tr, style: AppText.body),
      ),
    );
  }
}

/// The two batches, then what a customer pays for some of both.
class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.example);

  final _Example example;

  @override
  Widget build(BuildContext context) {
    final (:product, :base, :unit, :first, :second) = example;
    final batches = [first, second];
    final sold = first.sold + second.sold;

    return AppSection(
      title: product.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          for (final (index, batch) in batches.indexed) ...[
            Text(
              index == 0 ? 'batch_guide_first'.tr : 'batch_guide_second'.tr,
              style: AppText.strong,
            ),
            AppDetails({
              'stock'.tr: '${formatNumber(batch.stock)} $base',
              'expired_date'.tr: formatMonth(DateTime(batch.year, batch.month)),
              '${'sell_price'.tr} ($unit)': formatMoney(batch.price),
            }),
            const Divider(),
          ],
          Text(
            'batch_guide_sell'.trParams({'quantity': '$sold $unit'}),
            style: AppText.strong,
          ),
          for (final batch in batches)
            GuideAmount(
              formatPricedQuantity(batch.sold, batch.price, unit),
              batch.sold * batch.price,
            ),
          const Divider(),
          GuideAmount(
            'total'.tr,
            batches.fold(0, (sum, batch) => sum + batch.sold * batch.price),
            isSum: true,
          ),
        ],
      ),
    );
  }
}
