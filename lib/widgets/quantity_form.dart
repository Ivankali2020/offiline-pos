import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet to type a quantity instead of tapping + many times.
class QuantityForm extends StatefulWidget {
  const QuantityForm({
    super.key,
    required this.quantity,
    required this.min,
    this.max,
  });

  final int quantity;
  final int min;

  /// Null for no limit.
  final int? max;

  /// Resolves to the typed quantity, or null when cancelled.
  static Future<int?> show(
    BuildContext context, {
    required int quantity,
    int min = 1,
    int? max,
  }) {
    return AppBottomSheet.show<int>(
      context,
      title: 'quantity'.tr,
      child: QuantityForm(quantity: quantity, min: min, max: max),
    );
  }

  @override
  State<QuantityForm> createState() => _QuantityFormState();
}

class _QuantityFormState extends State<QuantityForm> {
  final _formKey = GlobalKey<FormState>();

  // Selected, so that typing replaces the old number.
  late final _quantity = TextEditingController(text: '${widget.quantity}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.quantity}'.length,
    );

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final error = widget.min == 0
        ? requiredCount(value)
        : requiredQuantity(value);
    if (error != null) return error;
    final max = widget.max;
    return max != null && int.parse(value!.trim()) > max
        ? 'quantity_max'.trParams({'max': formatNumber(max)})
        : null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, int.parse(_quantity.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _quantity,
            label: 'quantity'.tr,
            isRequired: true,
            keyboardType: TextInputType.number,
            validator: _validate,
            autofocus: true,
          ),
          FormActionButtons(confirmLabel: 'save'.tr, onConfirm: _save),
        ],
      ),
    );
  }
}
