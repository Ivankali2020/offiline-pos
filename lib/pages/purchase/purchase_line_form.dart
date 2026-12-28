import 'package:abpos/models/purchase_product.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet for the quantity and the prices of one product in a purchase.
class PurchaseLineForm extends StatefulWidget {
  const PurchaseLineForm({super.key, required this.line, required this.isNew});

  final PurchaseLine line;
  final bool isNew;

  /// Resolves to what was typed in, or null when cancelled.
  static Future<PurchaseLine?> show(
    BuildContext context, {
    required String title,
    required PurchaseLine line,
    bool isNew = false,
  }) {
    return AppBottomSheet.show<PurchaseLine>(
      context,
      title: title,
      child: PurchaseLineForm(line: line, isNew: isNew),
    );
  }

  @override
  State<PurchaseLineForm> createState() => _PurchaseLineFormState();
}

class _PurchaseLineFormState extends State<PurchaseLineForm> {
  final _formKey = GlobalKey<FormState>();
  late final _quantity = TextEditingController(text: '${widget.line.quantity}');
  late final _costPrice = TextEditingController(
    text: formatForInput(widget.line.costPrice),
  );
  late final _sellPrice = TextEditingController(
    text: formatForInput(widget.line.sellPrice),
  );

  @override
  void dispose() {
    _quantity.dispose();
    _costPrice.dispose();
    _sellPrice.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<PurchaseLine>(context, (
      quantity: int.parse(_quantity.text.trim()),
      costPrice: double.parse(_costPrice.text.trim()),
      sellPrice: double.parse(_sellPrice.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    const number = TextInputType.numberWithOptions(decimal: true);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _quantity,
            label: 'quantity'.tr,
            isRequired: true,
            keyboardType: TextInputType.number,
            validator: requiredQuantity,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.md,
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _costPrice,
                  label: 'buy_price'.tr,
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
              Expanded(
                child: CustomTextField(
                  controller: _sellPrice,
                  label: 'sell_price'.tr,
                  isRequired: true,
                  keyboardType: number,
                  validator: requiredPrice,
                ),
              ),
            ],
          ),
          FormActionButtons(
            confirmLabel: widget.isNew ? 'add'.tr : 'save'.tr,
            onConfirm: _save,
          ),
        ],
      ),
    );
  }
}
