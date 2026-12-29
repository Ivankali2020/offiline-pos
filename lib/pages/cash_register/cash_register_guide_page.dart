import 'dart:async';

import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const _openingCash = 10000.0;

typedef _Example = ({
  double sales,
  double expenses,
  double counted,
  double kbzPay,
  String? tip,
});

/// The names and the tips are translation keys.
const _examples = <String, _Example>{
  'register_guide_normal_day': (
    sales: 85000,
    expenses: -5000,
    counted: 90000,
    kbzPay: 0,
    tip: null,
  ),
  'register_guide_missing': (
    sales: 85000,
    expenses: -5000,
    counted: 89500,
    kbzPay: 0,
    tip: 'register_guide_missing_tip',
  ),
  'register_guide_kbzpay': (
    sales: 50000,
    expenses: 0,
    counted: 60000,
    kbzPay: 40000,
    tip: 'register_guide_kbzpay_tip',
  ),
};

/// Explains the cash register and turns it on or off.
class CashRegisterGuidePage extends StatelessWidget {
  const CashRegisterGuidePage({super.key});

  Future<bool> _change(BuildContext context, bool isOn) async {
    try {
      await Get.find<SettingsController>().setCashRegister(isOn);
      return true;
    } on RegisterOpenException {
      // Not awaited, because the guide is covered until this returns.
      if (context.mounted) unawaited(_askToClose(context));
      return false;
    }
  }

  Future<void> _askToClose(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'register_guide_still_open'.tr,
      message: 'register_guide_close_first'.tr,
      confirmLabel: 'register_guide_go'.tr,
    );
    if (confirmed == true) await Get.toNamed(AppRoutes.cashRegister);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => FeatureGuide(
        name: 'cash_register'.tr,
        isOn: Get.find<SettingsController>().usesCashRegister,
        turnOffMessage: 'register_guide_turn_off_text'.tr,
        onChanged: (isOn) => _change(context, isOn),
        builder: _buildGuide,
      ),
    );
  }

  Widget _buildGuide(Widget button) {
    return AppGuidePage(
      title: 'cash_register_guide_title'.tr,
      bottomBar: button,
      sections: [
        GuideTopics(
          title: 'feature_guide_needed'.tr,
          topics: [
            (
              icon: LucideIcons.circleCheck,
              name: 'feature_guide_useful'.tr,
              text: 'register_guide_useful_text'.tr,
            ),
            (
              icon: LucideIcons.circleMinus,
              name: 'feature_guide_not_needed'.tr,
              text: 'register_guide_not_needed_text'.tr,
            ),
          ],
        ),
        GuideTopics(
          title: 'guide_meaning'.tr,
          topics: [
            (
              icon: LucideIcons.banknote,
              name: 'register_guide_opening'.tr,
              text: 'register_guide_opening_text'.tr,
            ),
            (
              icon: LucideIcons.calculator,
              name: 'register_guide_expected'.tr,
              text: 'register_guide_expected_text'.tr,
            ),
            (
              icon: LucideIcons.scale,
              name: 'register_guide_difference'.tr,
              text: 'register_guide_difference_text'.tr,
            ),
          ],
        ),
        GuideSteps(
          title: 'feature_guide_how_to_use'.tr,
          steps: [
            'register_guide_step_open'.tr,
            'register_guide_step_sell'.tr,
            'register_guide_step_move'.tr,
            'register_guide_step_close'.tr,
          ],
        ),
      ],
      examplesTitle: 'register_guide_examples'.tr,
      examples: {
        for (final MapEntry(key: name, value: example) in _examples.entries)
          name.tr: _ExampleCard(name.tr, example),
      },
      notes: [
        'register_guide_note_sell'.tr,
        'register_guide_note_kbzpay'.tr,
        'register_guide_note_closed'.tr,
        'register_guide_note_drawing'.tr,
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.name, this.example);

  final String name;
  final _Example example;

  @override
  Widget build(BuildContext context) {
    final (:sales, :expenses, :counted, :kbzPay, :tip) = example;
    final expected = _openingCash + sales + expenses;

    return AppSection(
      title: name,
      child: Column(
        spacing: AppSpace.md,
        children: [
          GuideAmount('register_guide_opening'.tr, _openingCash),
          GuideAmount('register_guide_sales'.tr, sales),
          GuideAmount('register_guide_expenses'.tr, expenses),
          const Divider(),
          GuideAmount('register_guide_expected'.tr, expected, isSum: true),
          GuideAmount('register_guide_counted'.tr, counted),
          const Divider(),
          GuideAmount(
            'register_guide_difference'.tr,
            counted - expected,
            isSum: true,
          ),
          if (tip != null) ...[
            const Divider(),
            GuideRow(
              icon: LucideIcons.lightbulb,
              child: Text(
                tip.trParams({'amount': formatMoney(kbzPay)}),
                style: AppText.body,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
