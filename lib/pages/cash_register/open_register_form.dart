import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that opens the cash register. Suggests what stayed in the drawer
/// the last time.
class OpenRegisterForm extends StatefulWidget {
  const OpenRegisterForm({super.key, this.keptAmount});

  final double? keptAmount;

  static Future<void> show(BuildContext context) async {
    final kept = await Get.find<CashRegisterController>().findKeptAmount();
    if (!context.mounted) return;
    await AppBottomSheet.show<void>(
      context,
      title: 'register_open'.tr,
      child: OpenRegisterForm(keptAmount: kept),
    );
  }

  @override
  State<OpenRegisterForm> createState() => _OpenRegisterFormState();
}

class _OpenRegisterFormState extends State<OpenRegisterForm> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.keptAmount == null ? '' : formatForInput(widget.keptAmount),
  );
  final _name = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await Get.find<CashRegisterController>().openRegister(
        amount: double.parse(_amount.text.trim()),
        name: textOrNull(_name.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Opening the register failed: $error\n$stack');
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: [
          CustomTextField(
            controller: _amount,
            label: 'register_cash_in_drawer'.tr,
            isRequired: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: requiredPrice,
          ),
          CustomTextField(controller: _name, label: 'register_your_name'.tr),
          ElevatedButton(
            onPressed: _isSaving ? null : _open,
            child: Text('register_open_button'.tr),
          ),
        ],
      ),
    );
  }
}
