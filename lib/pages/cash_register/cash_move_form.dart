import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/app_choice_cards.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet for cash that moves without a sale, such as small change or money
/// for the bank.
class CashMoveForm extends StatefulWidget {
  const CashMoveForm({super.key});

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show<void>(
      context,
      title: 'register_cash_in_out'.tr,
      child: const CashMoveForm(),
    );
  }

  @override
  State<CashMoveForm> createState() => _CashMoveFormState();
}

class _CashMoveFormState extends State<CashMoveForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _isOut = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final amount = double.parse(_amount.text.trim());
    try {
      await Get.find<CashRegisterController>().addCashMove(
        amount: _isOut ? -amount : amount,
        note: textOrNull(_note.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Saving the cash failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        spacing: AppSpace.xl,
        children: [
          AppChoiceCards(
            options: {
              false: 'register_cash_in'.tr,
              true: 'register_cash_out'.tr,
            },
            selected: _isOut,
            onSelected: (isOut) => setState(() => _isOut = isOut),
          ),
          CustomTextField(
            controller: _amount,
            label: 'amount'.tr,
            isRequired: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: requiredAmount,
          ),
          CustomTextField(controller: _note, label: 'register_note'.tr),
          FormActionButtons(onConfirm: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
