import 'dart:math';

import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/pages/cash_register/register_report.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/utils/validators.dart';
import 'package:abpos/widgets/app_bottom_sheet.dart';
import 'package:abpos/widgets/form/custom_text_field.dart';
import 'package:abpos/widgets/form/form_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The sheet that closes the cash register. What should be in the drawer is only
/// shown after the count, so that nobody types that amount without counting.
class CloseRegisterForm extends StatefulWidget {
  const CloseRegisterForm({super.key, required this.register});

  final CashRegister register;

  static Future<void> show(BuildContext context, CashRegister register) {
    return AppBottomSheet.show<void>(
      context,
      title: 'register_close'.tr,
      child: CloseRegisterForm(register: register),
    );
  }

  @override
  State<CloseRegisterForm> createState() => _CloseRegisterFormState();
}

class _CloseRegisterFormState extends State<CloseRegisterForm> {
  static const _amountKeyboard = TextInputType.numberWithOptions(decimal: true);

  final _controller = Get.find<CashRegisterController>();
  final _formKey = GlobalKey<FormState>();
  final _counted = TextEditingController();
  final _kept = TextEditingController();
  final _name = TextEditingController();
  final _note = TextEditingController();

  /// Null until the drawer is counted.
  ({double counted, List<RegisterTotal> totals})? _result;
  bool _isSaving = false;

  @override
  void dispose() {
    _counted.dispose();
    _kept.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _showResult() async {
    if (!_formKey.currentState!.validate()) return;

    final counted = double.parse(_counted.text.trim());
    final totals = await _controller.findTotals(widget.register);
    if (!mounted) return;
    _kept.text = formatForInput(min(widget.register.openingAmount, counted));
    setState(() => _result = (counted: counted, totals: totals));
  }

  void _countAgain() {
    _counted.clear();
    setState(() => _result = null);
  }

  String? _validateKept(String? value) {
    final error = requiredPrice(value);
    if (error != null) return error;
    return double.parse(value!.trim()) > _result!.counted
        ? 'register_kept_too_much'.tr
        : null;
  }

  Future<void> _close() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await _controller.closeRegister(
        widget.register,
        counted: _result!.counted,
        kept: double.parse(_kept.text.trim()),
        name: textOrNull(_name.text),
        note: textOrNull(_note.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (error, stack) {
      debugPrint('Closing the register failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xl,
        children: result == null
            ? _buildCount()
            : _buildResult(result.counted, result.totals),
      ),
    );
  }

  List<Widget> _buildCount() => [
    CustomTextField(
      controller: _counted,
      label: 'register_count_drawer'.tr,
      isRequired: true,
      autofocus: true,
      keyboardType: _amountKeyboard,
      validator: requiredPrice,
    ),
    ElevatedButton(onPressed: _showResult, child: Text('register_next'.tr)),
  ];

  List<Widget> _buildResult(double counted, List<RegisterTotal> totals) => [
    RegisterReport(
      register: widget.register,
      totals: totals,
      expected: CashRegisterRepository.expectedCash(widget.register, totals),
      counted: counted,
    ),
    CustomTextField(
      controller: _kept,
      label: 'register_kept'.tr,
      isRequired: true,
      keyboardType: _amountKeyboard,
      validator: _validateKept,
    ),
    CustomTextField(controller: _name, label: 'register_your_name'.tr),
    CustomTextField(controller: _note, label: 'register_note'.tr),
    FormActionButtons(
      cancelLabel: 'register_count_again'.tr,
      onCancel: _countAgain,
      confirmLabel: 'register_close_button'.tr,
      onConfirm: _close,
      isLoading: _isSaving,
    ),
  ];
}
